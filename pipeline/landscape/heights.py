"""Heights for places outside England: whatever laser surveys there are, and a coarser national map in the gaps.

The surveys are tried in order, and each only fills what the ones before it left. A survey's file can exist and still be
empty at a place, so what counts is the heights that are in it.
"""

import io
import json
import math
import re
import zipfile
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from functools import cache

import numpy as np
import rasterio
from rasterio.transform import from_origin
from rasterio.warp import Resampling, reproject, transform_bounds
from scipy import ndimage

from .contours import sharpened
from .grids import EMPTY, filled, mosaic, shape_of
from .osm import Osm
from .shelves import levelled, sheer, shelved
from .web import FarZip, save

REMOTE = {"GDAL_DISABLE_READDIR_ON_OPEN": "EMPTY_DIR", "GDAL_HTTP_MAX_RETRY": 4, "GDAL_HTTP_RETRY_DELAY": 2}
COARSE, FINE = 1, 0.5  # metres to a cell, over the whole place and over its core
JOIN = 40  # metres over which a survey's heights run into the national map's
SMALL = 25  # metres. Gaps that reach less far than this from the survey are left for the laser step to fill
WORTH = 0.02  # the least of a place that a survey has to cover for its points to be worth downloading
RADAR = "https://copernicus-dem-30m.s3.eu-central-1.amazonaws.com"
CRAGGY = 14, 26  # degrees of slope at which radar begins to add knolls and gullies to the national map, and adds them all
KNOLL = 15  # metres. What radar adds or takes away by more than this is a tall wood, or a mistake
TERRAIN = "https://api.os.uk/downloads/v1/products/Terrain50/downloads?area=GB&format=ASCII+Grid+and+GML+%28Grid%29&redirect"
HEADING = re.compile(rb"\s*(ncols|nrows|xll\w+|yll\w+|cellsize|nodata_value)\s+(\S+)", re.IGNORECASE)


@dataclass
class Survey:
    """One laser survey. The files are addresses that GDAL can open, or None for a surface that wasn't published."""

    name: str
    ground: list
    surface: list | None
    points: tuple = ()  # where its .laz files are
    credit: str = ""
    source: str = ""  # its name in data/sources.json, where a country has more than one

    @property
    def has_tops(self):
        return self.surface is not None

    def read(self, box, size):
        """The ground, and the top of whatever stands on it, with nan where the survey has neither."""
        if not self.ground:
            return np.full((2, *shape_of(box, size)), np.nan, "f4")
        ground = mosaic(self.ground, box, size)
        if self.surface is None:
            return np.stack([ground, ground])
        surface = mosaic(self.surface, box, size) if self.surface else np.full_like(ground, np.nan)
        neither = np.isnan(ground) | np.isnan(surface)
        return np.where(neither, np.nan, np.stack([ground, surface]))


def fetch(job, find_surveys, find_national, fine, points=True):
    """Writes the GeoTIFFs that the laser step reads, and gets the points of the surveys that were used.

    Returns where on the 1 m grid no survey measured what stands on the ground, for canopy.py to fill.

    `find_surveys` lists the surveys of a place, best first. `find_national` gets the coarse map, as a function of a box and
    a size of cell, and is only called if there are gaps. `fine` is whether to keep half-metre heights too, and
    `points` whether to get the points.
    """
    folder = job.downloads / "laser"
    if any((folder / "ground").glob("*.tif")):
        print("  the heights are already here")
        return None
    surveys, national = find_surveys(job), cache(lambda: find_national(job))
    with rasterio.Env(**REMOTE):
        used, unmeasured = _write(job, folder, surveys, national, "", job.extent, COARSE)
        if fine and used:
            _write(job, folder, surveys, national, "fine-", job.core, FINE)
    files = [
        (address, folder / f"points-{number}-{survey.name}" / address.rsplit("/")[-1])
        for number, survey in enumerate(used)
        for address in (survey.points if points else ())
    ]
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(lambda each: save(*each), files))
    return unmeasured


def _write(job, folder, surveys, national, kind, box, size):
    """The heights of one area from every survey. Returns the surveys they came from, and where none measured the tops."""
    found = np.full((2, *shape_of(box, size)), np.nan, "f4")
    measured = np.zeros(found.shape[1:], bool)  # where a survey says how high the trees and buildings are
    used, told = [], []
    for survey in surveys:
        gaps = np.isnan(found[0])
        if not gaps.any():
            break
        new = survey.read(box, size)
        share = (gaps & ~np.isnan(new[0])).mean()
        if share:
            found = np.where(gaps, new, found)
            measured |= gaps & ~np.isnan(new[0]) & survey.has_tops
            if not kind:
                tops = "" if survey.has_tops else ", of the ground but not of what stands on it"
                about = {"name": survey.name, "share": round(float(share), 3), "credit": survey.credit}
                told.append(about | ({"source": survey.source} if survey.source else {}))
                print(f"  {survey.name} covers {share:.0%} of the place{tops}. Credit: {survey.credit}", flush=True)
        if share > WORTH:
            used.append(survey)
    if not kind:
        _say_what_is_missing(job, found[0])
        folder.mkdir(parents=True, exist_ok=True)
        (folder / "surveys.json").write_text(json.dumps(told), encoding="utf-8")  # basic.py credits them
    ground, gaps = found[0], np.isnan(found[0])
    if gaps.any():
        ground = patched(ground, national()(box, size), size)
        if (streets := job.downloads / "osm.json").exists():
            more = job.settings.get("bridges", []), job.settings.get("sea")
            osm = Osm(streets, job.grid)
            ground = shelved(ground, gaps, osm, box, size, *more)
            if (inland := job.settings.get("sheer_coast")) and more[1] is not None:
                ground = sheer(ground, gaps, osm, box, size, inland, more[1])
        if levels := job.settings.get("levels"):
            ground = levelled(ground, gaps, levels, box, size, job.grid.to_grid)
    surface = np.where(np.isnan(found[1]), ground, np.fmax(found[1], ground))
    for name, grid in (("ground", ground), ("surface", surface)):
        write_tif(folder / f"{kind}{name}" / "surveys.tif", job.grid.crs, box, size, np.nan_to_num(grid, nan=EMPTY)[None])
    return used, ~measured


def _say_what_is_missing(job, ground):
    (west, _, _, north), core = job.extent, job.core
    middle = ground[
        round((north - core[3]) / COARSE) : round((north - core[1]) / COARSE),
        round((core[0] - west) / COARSE) : round((core[2] - west) / COARSE),
    ]
    if (bare := np.isnan(middle).mean()) > 0.01:
        print(
            f"  No laser survey covers {bare:.0%} of the core. The ground there is from the coarse national map, "
            "and no tree or building can be measured",
            flush=True,
        )


def patched(ground, national, size):
    """A survey's ground with its larger gaps filled from the national map, moved up or down to meet it at the edge."""
    known = ~np.isnan(ground)
    if not known.any():
        return national.astype("f4")
    away, nearest = ndimage.distance_transform_edt(~known, return_indices=True)
    away *= size
    gap = ~known & (ndimage.maximum_filter(away, 2 * round(SMALL / size) + 1) > SMALL)
    found = np.where(gap, run_into(ground, national, away, nearest, size), ground)
    sea = gap & np.isnan(found)  # out at sea the map has nothing either
    if sea.any():
        # The nearest land, from whichever of the two has it. The survey alone can be a strip up a valley, far from the shore
        # and high above it, and the sea then stood as a wall along the coast.
        shore = found[tuple(ndimage.distance_transform_edt(np.isnan(found), return_indices=True)[1])]
        # Never above 0, or a shore that ends at the foot of a cliff would leave islands of that height out at sea
        found = np.where(sea, np.minimum(ndimage.uniform_filter(shore, round(JOIN / 2 / size)), 0), found)
    return found.astype("f4")


def run_into(ground, national, away, nearest, size):
    """The national map's heights, with the step between it and the survey spread over the first metres of the gap."""
    step = np.nan_to_num(ground - national)[tuple(nearest)]
    return national + ndimage.uniform_filter(step, round(JOIN / 2 / size)) * (1 - away / JOIN).clip(0, 1)


def britain(job):
    """Ordnance Survey's Terrain 50, which has a height every 50 metres, as a function like the one `coarse` returns.

    It comes as one zip of a small zip for every 10 km square, so only the squares that are needed are downloaded.
    With `contours` in place.json, the hills are made from the contours of the same product, which are sharper.
    """
    west, south, east, north = (round(edge) for edge in job.extent)
    squares = {square(x, y).lower() for x in (west - 200, east + 200) for y in (south - 200, north + 200)}
    pieces, country = [], FarZip(TERRAIN)
    for name in country:
        if name.rsplit("/")[-1].split("_")[0].lower() in squares:
            with zipfile.ZipFile(io.BytesIO(country.read(name))) as tile:
                pieces += [spots(*ascii_grid(tile.read(each))) for each in tile.namelist() if each.lower().endswith(".asc")]
    found = coarse(pieces, 50, job.extent)
    try:
        found = craggy(found, radar(job), job.extent)
    except rasterio.errors.RasterioIOError as error:
        print(f"  no radar heights, so the hills are smoother than they could be: {error}", flush=True)
    return sharpened(found, job.extent, squares) if job.settings.get("contours") else found


def radar(job):
    """Copernicus's heights every 30 metres, as a function like the one `coarse` returns. They include trees and roofs."""
    west, south, east, north = transform_bounds(job.grid.crs, 4326, *job.extent)
    names = [
        f"Copernicus_DSM_COG_10_{'N' if lat >= 0 else 'S'}{abs(lat):02d}_00_{'E' if lon >= 0 else 'W'}{abs(lon):03d}_00_DEM"
        for lat in range(math.floor(south), math.floor(north) + 1)
        for lon in range(math.floor(west), math.floor(east) + 1)
    ]

    def heights(box, size):
        rows, columns = shape_of(box, size)
        found = np.full((rows, columns), np.nan, "f4")
        with rasterio.Env(**REMOTE):
            for name in names:
                with rasterio.open(f"{RADAR}/{name}/{name}.tif") as source:
                    part = np.full_like(found, np.nan)
                    reproject(
                        rasterio.band(source, 1),
                        part,
                        dst_transform=from_origin(box[0], box[3], size, size),
                        dst_crs=job.grid.crs,
                        dst_nodata=np.nan,
                        resampling=Resampling.cubic,
                    )
                found = np.where(np.isnan(found), part, found)
        return found

    return heights


def craggy(smooth, radar, extent):
    """The national map with the knolls, crags and gullies that are too small for it, where a hill is steep.

    It has a height only every 50 metres, which leaves mountains as smooth as dunes. What radar sees between those heights is
    added to it. On gentle ground that would mostly be trees, roofs and noise, so there the national map stays as it is.
    """
    cell, spare = 10, 100
    box = (extent[0] - spare, extent[1] - spare, extent[2] + spare, extent[3] + spare)
    whole = smooth(box, cell)
    seen = radar(box, cell)
    apart = 50 // cell
    rows, columns = np.indices(seen.shape) / apart
    every = ndimage.gaussian_filter(filled(seen), 1)[::apart, ::apart]
    known = ndimage.map_coordinates(every, [rows, columns], order=3, mode="nearest")  # as smooth as the national map
    slope = np.degrees(np.arctan(np.hypot(*np.gradient(ndimage.gaussian_filter(filled(whole), 3), cell))))
    share = ((slope - CRAGGY[0]) / (CRAGGY[1] - CRAGGY[0])).clip(0, 1)
    more = np.nan_to_num(seen - known).clip(-KNOLL, KNOLL) * ndimage.gaussian_filter(share, 2)

    def heights(box, size):
        ground = smooth(box, size)
        rows, columns = shape_of(box, size)
        down, right = (np.mgrid[:rows, :columns] + 0.5) * size
        at = [(extent[3] + spare - box[3] + down) / cell - 0.5, (box[0] - extent[0] + spare + right) / cell - 0.5]
        return ground + ndimage.map_coordinates(more, at, order=1, mode="nearest")

    return heights


def square(x, y, size=10_000):
    """The name of a square of the British grid, 10 km or 1 km across, such as NY27 or NY2572."""
    letters = "ABCDEFGHJKLMNOPQRSTUVWXYZ"  # five rows of five, from the north-west, and each has 25 more inside it
    column, row = int(x // 100_000) + 10, 19 - int(y // 100_000)
    first, second = row // 5 * 5 + column // 5, row % 5 * 5 + column % 5
    figures = 1 if size == 10_000 else 2
    return letters[first] + letters[second] + "".join(f"{int(at % 100_000 // size):0{figures}}" for at in (x, y))


def ascii_grid(data):
    """An ESRI ASCII grid as its west edge, south edge, size of cell and heights, with nan for none.

    A file that stops part way has nan from there on. It is written from the north, and its last number may be cut in two.
    """
    about, end = heading(data)
    cell = about["cellsize"]
    west, south = (about.get(f"{axis}llcorner", about.get(f"{axis}llcenter", 0) - cell / 2) for axis in "xy")
    rows, columns = int(about["nrows"]), int(about["ncols"])
    values = data[end:].split()
    if (missing := rows * columns - len(values)) > 0:
        values = values[:-1] + [b"nan"] * (missing + 1)
    grid = np.array(values, "f8").reshape(rows, columns)
    grid[(grid == about.get("nodata_value", EMPTY)) | (grid <= -90)] = np.nan
    return west, south, cell, grid


def heading(data):
    """The lines at the top of an ASCII grid, and where they end."""
    about, end = {}, 0
    while line := HEADING.match(data, end):
        about[line[1].decode().lower()] = float(line[2])
        end = line.end()
    return about, end


def spots(west, south, cell, grid):
    """A grid as the south-west corner of each of its cells, and the height there."""
    row, column = np.indices(grid.shape)
    return west + column.ravel() * cell, south + (grid.shape[0] - 1 - row.ravel()) * cell, grid.ravel()


def coarse(pieces, cell, extent, change=None, soften=0):
    """A coarse map as a function that gives its heights for a box and a size of cell.

    Each piece is the south-west corners of some of its cells, and their heights. `change` turns positions on the place's
    grid into the map's own, where that is different. `soften` is how many cells to round its creases over, for a map
    that was itself filled in from fewer heights than it has cells.
    """
    change = change or (lambda x, y: (x, y))
    x, y = change(*(np.array(each, float) for each in zip(*[(x, y) for x in extent[::2] for y in extent[1::2]])))
    spare = 5 + 4 * soften  # cells beyond the place, so that its edge isn't the edge of what is rounded
    low = np.floor(np.array([x.min(), y.min()]) / cell) - spare
    high = np.ceil(np.array([x.max(), y.max()]) / cell) + spare
    grid = np.full((high - low).astype(int)[::-1], np.nan)
    for east, north, height in pieces:
        column, row = (east // cell - low[0]).astype(int), (north // cell - low[1]).astype(int)
        inside = (column >= 0) & (row >= 0) & (column < grid.shape[1]) & (row < grid.shape[0])
        grid[row[inside], column[inside]] = height[inside]
    smooth = filled(grid) if not np.isnan(grid).all() else grid
    if soften:
        smooth = softened(smooth, soften)

    def heights(box, size):
        rows, columns = shape_of(box, size)
        x, y = np.meshgrid(box[0] + (np.arange(columns) + 0.5) * size, box[3] - (np.arange(rows) + 0.5) * size)
        x, y = change(x, y)
        at = [y / cell - low[1] - 0.5, x / cell - low[0] - 0.5]
        found = ndimage.map_coordinates(smooth, at, order=3, prefilter=False, mode="nearest")  # straight lines look like steps
        found[np.isnan(ndimage.map_coordinates(grid, at, order=1, cval=np.nan))] = np.nan
        return found

    return heights


def softened(grid, cells):
    """A grid with its creases rounded off, and its summits left nearly as high as they were.

    Blurring alone takes metres off a summit. So what the blur took away is blurred too and put back, which returns the
    height of whole hills but not the creases.
    """
    blurred = ndimage.gaussian_filter(grid, cells)
    return blurred + ndimage.gaussian_filter(grid - blurred, cells)


def write_tif(path, crs, box, size, layers):
    """Saves layers of a grid as a GeoTIFF."""
    path.parent.mkdir(parents=True, exist_ok=True)
    count, rows, columns = layers.shape
    form = {"driver": "GTiff", "width": columns, "height": rows, "count": count, "dtype": layers.dtype, "compress": "deflate"}
    if layers.dtype != "uint8":
        form["nodata"] = EMPTY
    with rasterio.open(path, "w", crs=crs, transform=from_origin(box[0], box[3], size, size), **form) as file:
        file.write(layers)
