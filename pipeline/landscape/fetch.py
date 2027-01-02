"""Downloads what a landscape is made from. No account or key is needed for any of it.

The laser survey here is England's. scotland.py, wales.py, northern_ireland.py and rivers.py find the others, and
heights.py puts them together. To use a survey of your own, put its GeoTIFFs in the folders named in `LASER`, under
build/downloads/<place>/laser/. This step leaves a folder alone if somebody else's files are in it.
"""

import json
import re
import shutil
import time
import urllib.parse
import urllib.request
import zipfile
from concurrent.futures import ThreadPoolExecutor

from ..geo import IRISH
from ..shapes import Problem
from . import DOWNLOADS, beyond, canopy, heights, northern_ireland, openstreetmap, rivers, scotland, wales
from .grids import grown
from .web import AGENT, CUT_OFF, ask

OURS = re.compile(r"[A-Z]{2}\d{4}-\d{4}[-.]")  # how the tiles saved here are named
OVERPASS = ("overpass-api.de", "overpass.private.coffee", "overpass.kumi.systems")
SURVEY = "https://environment.data.gov.uk/tiles/collections/survey/search"
LISTED_IN_SCOTLAND = "https://inspire.hes.scot/arcgis/rest/services/HES/HES_Designations/MapServer/0"
LISTED = "https://services-eu1.arcgis.com/ZOdPfBS3aqqDYPUQ/arcgis/rest/services/National_Heritage_List_for_England_NHLE_v02_VIEW/FeatureServer/0"
FORESTRY = "https://services2.arcgis.com/mHXjwgl3OARRqqD4/arcgis/rest/services/"
OLDEST_FINE = 2010  # half-metre heights from before this are less use than newer ones every metre
WOODS = {
    "stands.json": FORESTRY + "Forestry_England_Subcompartments/FeatureServer/0",
    "woods.json": FORESTRY + "National_Forest_Inventory_GB_2025/FeatureServer/0",
}

# Folder, product, which year in place.json, and how fine. `{year}` folders repeat for every flight.
LASER = (
    ("ground", "lidar_composite_dtm", "survey", "1"),
    ("surface", "lidar_composite_first_return_dsm", "survey", "1"),
    ("canopy", "national_lidar_programme_vom", "flights", "1"),
    ("brightness-{year}", "national_lidar_programme_intensity", "flights", "1"),
    ("points-{year}", "national_lidar_programme_point_cloud", "flights", "1"),
    ("fine-ground", "lidar_tiles_dtm", "fine", "0.5"),
    ("fine-surface", "lidar_tiles_dsm", "fine", "0.5"),
    ("low-tide", "lidar_tiles_dtm", "low_tide", "1"),
    ("cliffs-{year}", "lidar_point_cloud", "cliffs", "NaN"),
)
# The national programme leaves out the Isles of Scilly, which the Agency flies by themselves. Those flights have no model of
# the crowns or picture of the brightness, which the laser step can do without, and "NaN" is how fine a cloud of points is.
ISLANDS = (
    ("ground", "lidar_composite_dtm", "survey", "1"),
    ("surface", "lidar_composite_last_return_dsm", "survey", "1"),
    ("points-{year}", "lidar_point_cloud", "flights", "NaN"),
    *LASER[-4:],
)


def run(job):
    for name, get in {"osm.json": _osm, "rivers.json": _rivers, "listed.json": _listed, **dict.fromkeys(WOODS, _woods)}.items():
        path = job.downloads / name
        if path.exists():
            print(f"  {name} is already here")
            continue
        found = get(job, name)
        path.write_text(json.dumps(found), encoding="utf-8")
        print(f"  {name}: {len(found.get('elements') or found.get('features') or [])} things")
    unmeasured = survey(job)
    if job.grid is IRISH and "laser" in job.settings:
        northern_ireland.fetch_photo(job)
    if unmeasured is not None:
        canopy.fetch(job, unmeasured)


def survey(job, points=True):
    """Gets the best laser survey for the place, and the points it was made from unless only the heights are wanted.

    Returns where on the 1 m grid no survey measured what stands on the ground, or None if that isn't known.
    """
    if job.country == "Scotland":
        return heights.fetch(job, scotland.surveys, heights.britain, fine=True, points=points)
    if job.country == "Wales":
        return heights.fetch(job, wales.surveys, heights.britain, fine=False, points=points)
    if job.grid is not IRISH:
        return _laser(job, points)
    if "laser" in job.settings:
        return northern_ireland.fetch_laser(job)
    return heights.fetch(job, rivers.surveys, northern_ireland.national, fine=False, points=points)


def lonlat_box(grid, box):
    """The longitudes and latitudes that hold a box on the grid, as west, south, east, north."""
    corners = grid.to_lonlat([(x, y) for x in (box[0], box[2]) for y in (box[1], box[3])])
    longitudes, latitudes = zip(*corners)
    return min(longitudes), min(latitudes), max(longitudes), max(latitudes)


def _osm(job, _):
    """Everything within 1.5 km of the place, from our own copy if it has the place, or from a free server."""
    west, south, east, north = around = lonlat_box(job.grid, grown(job.extent, 1500))
    if found := openstreetmap.read(around, DOWNLOADS / "openstreetmap"):
        return found
    box = f"({south},{west},{north},{east})"
    boundary = f"relation({job.settings['osm_relation']})" if "osm_relation" in job.settings else f"relation{box}[leisure=park]"
    query = (
        f"[out:json][timeout:170];{boundary}->.p;relation{box}->.r;(way{box};way(r.p);)->.w;"
        "(node" + box + ";node(w.w););out body;.w out body;(.r;.p;);out body;"
    )
    return _overpass(query)


def _rivers(job, _):
    """The lakes and rivers for some way round the place, which its map goes on with past the edge."""
    west, south, east, north = around = lonlat_box(job.grid, grown(job.extent, beyond.REACH))
    if found := openstreetmap.read(around, DOWNLOADS / "openstreetmap", only_water=True):
        return found
    box = f"({south},{west},{north},{east})"
    wanted = f"way{box}[natural=water];way{box}[waterway=river];relation{box}[natural=water]"
    return _overpass(f"[out:json][timeout:170];({wanted};);(._;way(r);node(w););out body;")


def _overpass(query):
    data = urllib.parse.urlencode({"data": query}).encode()
    for wait in (60, 180, 0):  # they are free and often busy, so give them time between rounds
        for server in OVERPASS:
            try:
                return json.loads(ask(f"https://{server}/api/interpreter", data, "application/x-www-form-urlencoded", tries=1))
            except (*CUT_OFF, ValueError) as error:
                print(f"  {server} didn't answer: {error}", flush=True)
        time.sleep(wait)
    raise Problem("No OpenStreetMap server answered. Try again in a few minutes")


def _layer(address, job):
    """Every feature of an open ArcGIS layer that touches the place, in metres on its grid."""
    code = job.grid.crs.removeprefix("EPSG:")
    found = []
    while True:
        query = {
            "where": "1=1",
            "geometry": ",".join(map(str, job.extent)),
            "geometryType": "esriGeometryEnvelope",
            "inSR": code,
            "outSR": code,
            "spatialRel": "esriSpatialRelIntersects",
            "outFields": "*",
            "f": "geojson",
        }
        if found:  # Scotland's service refuses to be asked for later pages, but has never needed to be
            query["resultOffset"] = len(found)
        page = json.loads(ask(f"{address}/query?{urllib.parse.urlencode(query)}"))
        if "features" not in page:
            raise Problem(f"{address} answered: {page.get('error', page)}")
        found += page["features"]
        more = page.get("exceededTransferLimit") or page.get("properties", {}).get("exceededTransferLimit")
        if not page["features"] or not more:
            return {"type": "FeatureCollection", "features": found}


def _listed(job, _):
    """The listed buildings in the place. The other lists are given the names that England's has for the same facts."""
    if job.grid is IRISH:
        return northern_ireland.listed(job)
    if job.country == "Scotland":
        found, (list_, number, name, grade) = _layer(LISTED_IN_SCOTLAND, job), ("HES", "DES_REF", "DES_TITLE", "CATEGORY")
    elif job.country == "Wales":
        found, (list_, number, name, grade) = wales.listed(job), ("Cadw", "RecordNumber", "Name", "Grade")
    else:
        return _layer(LISTED, job)
    for feature in found["features"]:
        about = feature["properties"]
        feature["properties"] = {"listing": f"{list_} {about[number]}", "Name": about[name], "Grade": about[grade]}
    return found


def _woods(job, name):
    """What is planted. These two lists stop at the Irish Sea."""
    return {"type": "FeatureCollection", "features": []} if job.grid is IRISH else _layer(WOODS[name], job)


def _laser(job, points=True):
    years = job.settings.get("laser", {})
    tiles = _tiles(job.grid, job.extent) if years else []
    wanted = []
    for folder, product, which, fineness in _products(tiles):
        if which in ("flights", "cliffs") and not points:  # the rest is enough to compare a building with
            continue
        named = years.get(which)
        for year in named if isinstance(named, list) else [named]:
            path = job.downloads / "laser" / folder.format(year=year)
            if year and all(OURS.match(file.name) for file in path.glob("*")):
                wanted.append((path, product, str(year), fineness))
    if not wanted:
        print("  place.json doesn't name a laser survey, or it was put here by hand")
        return
    jobs = []
    for path, product, year, fineness in wanted:
        found = [t for t in tiles if (t["product"]["id"], t["year"]["id"], t["resolution"]["id"]) == (product, year, fineness)]
        if not found:
            raise Problem(f"There is no {product} for {year} at {fineness} m here. {_choices(tiles, product)}")
        jobs += [(path, tile) for tile in found]
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(lambda job: _tile(*job), jobs))


def _tiles(grid, extent):
    """Every file that the Environment Agency has for an area."""
    west, south, east, north = extent
    ring = grid.to_lonlat([(west, south), (east, south), (east, north), (west, north), (west, south)])
    area = json.dumps({"type": "Polygon", "coordinates": [ring]}).encode()
    return json.loads(ask(SURVEY, area, "application/geo+json"))["results"]


def _products(tiles):
    """Which files to use of the ones there are."""
    return LASER if any(tile["product"]["id"] == LASER[1][1] for tile in tiles) else ISLANDS


def best_years(grid, extent, core):
    """What to put under `laser` in place.json: the newest years that have every file for the place."""
    years, products = {}, _products(_tiles(grid, extent))
    for which, area in (("survey", extent), ("flights", extent), ("fine", core)):
        tiles = _tiles(grid, area)
        sets = []
        for _, product, of, fineness in products:
            if of == which:
                found = {}
                for tile in tiles:
                    if (tile["product"]["id"], tile["resolution"]["id"]) == (product, fineness):
                        found.setdefault(int(tile["year"]["id"]), set()).add(tile["tile"]["id"])
                most = max(map(len, found.values()), default=0)
                sets.append({year for year, names in found.items() if which == "flights" or len(names) == most})
        years[which] = sorted(set.intersection(*sets), reverse=True)
    if not years["survey"]:
        raise Problem("The Environment Agency has no laser survey of the whole place")
    chosen = {"survey": years["survey"][0]}
    if products is ISLANDS:  # each flight covers it all, and one from after the heights were made may not fit them
        years["flights"] = [year for year in years["flights"] if year <= chosen["survey"]][:1]
    if years["fine"] and years["fine"][0] >= OLDEST_FINE:
        chosen["fine"] = years["fine"][0]
    return chosen | ({"flights": years["flights"]} if years["flights"] else {})


def _choices(tiles, product):
    years = sorted({f"{t['year']['id']} at {t['resolution']['id']} m" for t in tiles if t["product"]["id"] == product})
    return f"There is: {', '.join(years)}" if years else "There is none for any year"


def _full(path):
    """Whether a zip came whole. One that was cut short has no index at its end, and the server sometimes sends an empty one."""
    if not zipfile.is_zipfile(path):
        return False
    with zipfile.ZipFile(path) as file:
        return bool(file.namelist())


def _tile(path, tile):
    """One survey tile, unpacked into its folder. Point clouds stay zipped until they are read."""
    name = f"{tile['tile']['id']}-{tile['year']['id']}"
    path.mkdir(parents=True, exist_ok=True)
    if any(file.suffix != ".part" for file in path.glob(f"{name}[-.]*")):
        return
    part, done = path / f"{name}.part", path / f"{name}.zip"
    for left in reversed(range(6)):
        request = urllib.request.Request(tile["uri"] + "?subscription-key=public", headers=AGENT)
        try:
            with urllib.request.urlopen(request, timeout=300) as answer, open(part, "wb") as file:
                shutil.copyfileobj(answer, file, 1 << 20)
            if _full(part):
                break
        except CUT_OFF:
            pass
        if not left:
            part.unlink(missing_ok=True)
            raise Problem(f"{tile['label']} would not download. Run this step again to carry on")
        time.sleep(10)
    if path.name.startswith(("points", "cliffs")):
        part.rename(done)
    else:
        with zipfile.ZipFile(part) as file:
            for inside in file.namelist():
                if inside.lower().endswith((".tif", ".tiff")) and "_HS_" not in inside:  # HS is only a picture of the hills
                    with file.open(inside) as source, open(path / f"{name}-{inside.rsplit('/')[-1]}", "wb") as target:
                        shutil.copyfileobj(source, target, 1 << 20)
        part.unlink()
    print(f"  {tile['label']}")
