"""Writes what the map can show and name besides buildings: plants, water, paths, woods, walks and official lists."""

import base64
import json
import re

import mapbox_earcut as earcut
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree
from shapely import contains_xy
from shapely.geometry import LineString, Point, mapping
from shapely.geometry import box as rectangle
from shapely.ops import transform, unary_union

from . import beyond, gardens
from .grids import burn, grown
from .osm import Osm, _named, metres
from .trees import footprints

NEARBY = 250  # metres around the place that can still be clicked
CLOSE = 14  # metres from a listing's point to the building that it is taken to be about
JOIN = 25  # metres between pieces of a walk that are drawn as one line
WEIR = 0.8  # half the width of a weir, in metres, as in pipeline/survey_shapes.py
WEIR_ENDS = 4  # metres
SQUARE = 15  # metres along the pieces of a river
AROUND = 18  # metres round a point that its water level is taken from
LEVEL = 0.25  # metres that the water in a lake seems to differ by in the survey
POND = 3000  # square metres. Smaller water than this is flat
SLIVER = 0.5  # square metres
CELL = 64  # metres along the squares that the map draws plants in
# The shapes that site/public/js/plants.js can draw. New ones go at the end, because the order decides how each plant varies.
FORMS = ("round", "spreading", "birch", "pine", "spruce", "cedar", "yew", "lime", "shrub", "goblet", "mound", "spike", "daisy",
         "grass", "rosette", "bigleaf", "upright", "climber", "fan", "cordon", "mat", "reed", "weeping", "column", "open",
         "willow", "pollard", "dome", "candles", "airy", "evergreen", "evergreen-dome", "conical", "fastigiate", "redwood", "monkey-puzzle",
         "pleached", "palm", "bamboo", "magnolia", "coast-redwood", "swamp-cypress")  # fmt: skip
VARIATIONS = 3  # of each shape
TIDE = 5  # metres above the sea in the survey that a high tide can reach
GUESSED = 4  # as in KNOWN in pipeline/downloads.py
AREAS = ("natural", "landuse", "leisure", "amenity", "tourism", "golf")
POINTS = ("amenity", "tourism", "historic", "natural", "leisure", "information", "shop", "man_made")
# Not `description`: mappers write notes to each other in it, such as warnings and fees
SHOWN = {
    "name", "highway", "surface", "natural", "landuse", "leisure", "waterway", "barrier", "ref", "wood", "leaf_type", "species",
    "taxon", "genus", "operator", "access", "bicycle", "horse", "foot", "amenity", "tourism", "historic", "start_date",
    "width", "bridge", "designation", "cuisine", "opening_hours", "website", "wikidata", "wikipedia", "building",
    "shop", "sport", "golf", "man_made", "information", "denticles", "leaf_cycle", "addr:housename", "addr:housenumber",
    "addr:street", "memorial", "inscription", "backrest", "material",
}  # fmt: skip
SMALL_WORDS = {"a", "and", "at", "by", "for", "in", "of", "on", "over", "the", "to", "with"}


def run(job):
    osm = Osm(job.downloads / "osm.json", job.grid)
    ground = np.load(job.work / "laser.npz")
    _write(job, "plants.json", _plants(job, osm, ground["canopy"]))
    _write(job, "features.json", {"type": "FeatureCollection", "features": _features(job, osm)})
    drawn = {*job.place.measured, *(name for building in job.place.buildings for name in building.osm)}
    # A part of a building has the building's facts too, such as its name
    whole = {name: blocks[0]["properties"].get("part_of") for name, blocks in job.place.measured.items()}
    facts = {name: osm.tags.get(whole.get(name), {}) | osm.tags[name] for name in sorted(drawn) if name in osm.tags}
    _write(job, "buildings.json", facts)
    _write(job, "walks.json", [_walk(job, osm, walk) for walk in job.settings.get("walks", [])])
    _write(job, "listed.json", _listed(job, osm))
    _write(job, "water.json", {**_water(job, osm, ground["ground"]), "beyond": beyond.water(job, osm)})


def _write(job, name, content):
    (job.out / name).write_text(json.dumps(content, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")


# ---------- plants


def _plants(job, osm, canopy):
    """Every tree and plant, packed as whole numbers and sorted so that the map can draw each square and shape in one go."""
    library = job.place.library.plants
    trees = np.load(job.work / "trees.npz")
    random = np.random.default_rng(1)
    names = trees["kinds"][trees["kind"]]
    turns = random.uniform(0, 2 * np.pi, len(names))
    groups = [(names, trees["x"], trees["y"], trees["height"], trees["spread"], trees["known"], turns)]
    core = np.load(job.work / "laser-core.npz")["brightness"]
    for garden in gardens.of(job.place):
        if planted := garden.planting(core, job.core):
            kind, u, v, height, spread, known, turn = (np.array(column) for column in zip(*planted))
            groups.append((kind, *garden.grid(u, v).T, height, spread, known, turn))
    if reedy := osm.drawn_water(job.settings, job.extent, quays=False):
        groups.append(_reeds(job, osm, canopy, reedy))
    names, x, y, height, spread, known, turn = (np.concatenate(column) for column in zip(*groups))

    kinds = [name for name in library if name in set(names.tolist())]
    kind = np.array([kinds.index(name) for name in names.tolist()], int)  # whole numbers even where there are none
    form = np.array([FORMS.index(library[name]["form"]) for name in kinds], int)[kind]
    variation = np.arange(len(kind)) * 7919 % VARIATIONS
    west, south, east, north = job.extent
    x, y = x - west, y - south
    step = step_for(max(east - west, north - south))
    columns = int(np.ceil((east - west) / CELL))
    square = np.floor(y / CELL).astype(int) * columns + np.floor(x / CELL).astype(int)
    order = np.lexsort((kind, variation, form, square))
    x, y, height, spread, known, turn, kind, form, variation, square = (
        column[order] for column in (x, y, height, spread, known, turn, kind, form, variation, square)
    )
    shape = form * VARIATIONS + variation
    starts = np.flatnonzero(np.r_[len(x) > 0, (np.diff(square) != 0) | (np.diff(shape) != 0)])
    runs = np.c_[square[starts], shape[starts], starts, np.diff(np.r_[starts, len(x)])]
    print(f"  {len(x):,} plants of {len(kinds)} kinds")
    return {
        "kinds": kinds,
        "forms": FORMS,
        "n": len(x),
        "cell": CELL,
        "cols": columns,
        "west": west - job.origin[0],
        "south": south - job.origin[1],
        "step": step,
        "x": _packed(x / step, "<u2"),
        "y": _packed(y / step, "<u2"),
        "h": _packed(height * 20, "<u2"),
        "r": _packed(spread * 40, "<u2"),
        "kind": _packed(kind, "u1"),
        "basis": _packed(known, "u1"),
        "rot": _packed(np.mod(turn, 2 * np.pi) / (2 * np.pi) * 255, "u1"),
        "runs": _packed(runs, "<i4"),
        "nruns": len(runs),
    }


def step_for(length):
    """The metres that one step of a packed position is, so that the far side of a wide place can still be counted to."""
    return max(0.1, float(np.ceil(length / 65535 * 100) / 100))


def _packed(numbers, kind):
    limit = np.iinfo(kind).max
    return base64.b64encode(np.ascontiguousarray(np.round(numbers).clip(0, limit).astype(kind)).tobytes()).decode()


def _reeds(job, osm, canopy, water):
    """Clumps of reeds along the water's edge, wherever the laser shows something low growing there."""
    lake = burn(water, job.extent, 1) > 0
    out = ndimage.distance_transform_edt(lake) - ndimage.distance_transform_edt(~lake)
    over = [way for way in osm.ways if "bridge" in osm.tags[way] or osm.tags[way].get("man_made") == "pier"]
    bridges = [LineString(osm.line(way)).buffer(9) for way in over]
    solid = ndimage.binary_dilation(footprints(job), iterations=2) | (burn(bridges, job.extent, 1) > 0)
    if "sea" in job.settings:  # none grow where the tide comes up a river: what the laser shows there is boulders and boats
        tidal = np.load(job.work / "laser.npz")["ground"] < job.settings["sea"] + TIDE
        solid |= ndimage.binary_dilation(tidal, iterations=4)  # with the walls and banks beside it
    if bare := [osm.area(way).buffer(9) for way in job.settings.get("without_reeds", [])]:
        solid |= burn(bare, job.extent, 1) > 0
    row, column = np.nonzero((out > -1.5) & (out < 7) & (canopy > 0.35) & (canopy < 2.6) & ~solid)
    random = np.random.default_rng(7)
    chosen = random.random(len(row)) < 0.3
    row, column = row[chosen], column[chosen]
    count = len(row)
    x, y = job.extent[0] + column + random.random(count), job.extent[3] - row - random.random(count)
    height = canopy[row, column].clip(0.9, 2.2)
    same = np.full(count, "reed"), np.full(count, 0.7), np.full(count, GUESSED)
    return same[0], x, y, height, same[1], same[2], random.uniform(0, 2 * np.pi, count)


# ---------- everything from OpenStreetMap that can be clicked


def _features(job, osm):
    """Paths, water, woods, fields and single things, the largest first so that small ones are drawn over them."""
    west, south, east, north = grown(job.extent, NEARBY)
    found = []

    def add(name, kind, geometry, middle, area=0):
        if west < middle[0] < east and south < middle[1] < north:
            tags = {key: value for key, value in osm.tags[name].items() if key in SHOWN}
            found.append(
                {"type": "Feature", "properties": {"id": name, "k": kind, "a": round(area), **tags}, "geometry": geometry}
            )

    for name in osm.ways:
        tags = osm.tags[name]
        kind = _kind(tags, osm.closed(name))
        if "building" in tags or not kind or (kind == "area" and tags.get("landuse") == "farmland" and "name" not in tags):
            continue
        points = [_six(point) for point in osm.lonlat(name)]
        middle = osm.line(name).mean(0)
        if kind == "line":
            add(name, kind, {"type": "LineString", "coordinates": points}, middle)
        else:
            add(name, kind, {"type": "Polygon", "coordinates": [points]}, middle, osm.area(name).area)
    for name in osm.members:
        tags = osm.tags[name]
        if tags.get("type") == "multipolygon" and "building" not in tags and any(key in tags for key in AREAS[:3]):
            area = osm.area(name)
            if not area.is_empty:
                add(name, "area", _lonlat(job.grid, area.simplify(0.5)), area.centroid.coords[0], area.area)
    for name in osm.nodes:
        tags = osm.tags[name]
        if any(key in tags for key in POINTS) or ("barrier" in tags and "name" in tags):
            add(name, "point", {"type": "Point", "coordinates": _six(osm.nodes[name])}, osm.point(name))
    print(f"  {len(found):,} things from OpenStreetMap")
    return sorted(found, key=lambda feature: -feature["properties"]["a"])


def _kind(tags, closed):
    if ("highway" in tags and tags.get("area") != "yes") or "waterway" in tags or "barrier" in tags:
        return "line"
    if tags.get("natural") == "tree_row":
        return "line"
    return "area" if closed and any(key in tags for key in AREAS) else None


def _six(point):
    return [round(float(value), 6) for value in point]


def _lonlat(grid, shape):
    """A shape on the grid as GeoJSON."""
    moved = mapping(transform(lambda x, y: np.asarray(grid.to_lonlat(np.stack([x, y], -1))).T, shape))

    def rounded(part):
        return [rounded(p) for p in part] if isinstance(part[0], (list, tuple)) else _six(part)

    return {"type": moved["type"], "coordinates": rounded(moved["coordinates"])}


# ---------- walks


def _walk(job, osm, walk):
    """One walk, as lines that can be followed. The ways of a route come in any order, so they are put end to end here.

    A long route that goes on far beyond the place, such as a national trail, is cut at the place's edge.
    """
    named = walk["osm"]
    if named[0] == "w":  # not a route there, so place.json names the paths it takes
        tags, ways = {}, named.split(";")
    else:
        tags, ways = osm.tags.get(named, {}), [way for way, _ in osm.members.get(named, [])]
    pieces = [osm.line(way) for way in ways if way in osm.ways]
    if len(pieces) < len(ways):
        cut = [LineString(piece).intersection(rectangle(*job.extent)) for piece in pieces]
        cut = [line for part in cut for line in getattr(part, "geoms", [part])]
        pieces = [np.array(line.coords) for line in cut if line.geom_type == "LineString" and not line.is_empty]
    kilometres = round(sum(map(metres, pieces)) / 1000, 1)
    parts = in_order(pieces)
    print(f"  {walk['name']}: {kilometres} km in {len(parts)} parts")
    return {
        "id": walk["osm"],
        "name": walk["name"],
        "full": tags.get("name", walk["name"]),
        "km": kilometres,
        "web": tags.get("website"),
        "parts": [np.round(np.array(part) - job.origin, 1).ravel().tolist() for part in parts],
    }


def in_order(pieces):
    """Lines joined end to end, taking the nearest next each time, from whichever start leaves the smallest gaps."""
    best = min((_chained(pieces, first, turned) for first in range(len(pieces)) for turned in (False, True)), default=(0, []))
    parts = []
    for number, turned in best[1]:
        line = pieces[number][::-1] if turned else pieces[number]
        if parts and np.hypot(*(line[0] - parts[-1][-1])) < JOIN:
            parts[-1] += list(line[1:])
        else:
            parts.append(list(line))
    return sorted(parts, key=len, reverse=True)


def _chained(pieces, first, turned):
    """Metres jumped, and which piece comes when and whether it is walked backwards."""
    ends = np.array([(piece[0], piece[-1]) for piece in pieces])
    order, jumped = [(first, turned)], 0.0
    left = np.ones(len(pieces), bool)
    left[first] = False
    at = ends[first][0 if turned else 1]
    while left.any():
        far = np.hypot(*np.moveaxis(ends - at, -1, 0))
        far[~left] = np.inf
        number, end = np.unravel_index(far.argmin(), far.shape)
        jumped += far[number, end] if far[number, end] > 3 else 0
        order.append((int(number), bool(end)))
        left[number] = False
        at = ends[number][1 - end]
    return jumped, order


# ---------- official lists


def _listed(job, osm):
    """Every listed building in the place, with the building it is taken to be about where one is close enough.

    A building's own file has the last word on which listing is its own.
    """
    path = job.downloads / "listed.json"
    if not path.exists():
        return []
    ours = {entry for building in job.place.buildings for entry in building.ids.get("listing", [])}
    boundary = osm.area(f"r{job.settings['osm_relation']}").buffer(60) if "osm_relation" in job.settings else None
    outlines = {name: area for name, area in (osm.buildings() | osm.parts()).items() if name in job.place.measured}
    found = []
    for feature in json.loads(path.read_text(encoding="utf-8"))["features"]:
        about, at = feature["properties"], feature["geometry"]["coordinates"]
        x, y = at if feature["geometry"]["type"] == "Point" else at[0]
        entry = {
            "listing": about.get("listing") or f"NHLE {about['ListEntry']}",
            "name": _title(about["Name"]),
            "grade": about["Grade"],
        }
        if entry["listing"] not in ours:
            if boundary is not None and not contains_xy(boundary, x, y):
                continue
            far, name = min(((area.distance(Point(x, y)), name) for name, area in outlines.items()), default=(np.inf, None))
            if far < CLOSE:
                entry["osm"] = name
        found.append(entry)
    print(f"  {len(found)} listed buildings")
    return found


def _title(name):
    """The older entries are all in capitals."""
    if name != name.upper():
        return name.strip()
    words = re.sub(r"\s+", " ", name.strip()).lower().split(" ")
    return " ".join(
        w if i and w in SMALL_WORDS else re.sub(r"[a-z]", lambda m: m[0].upper(), w, count=1) for i, w in enumerate(words)
    )


# ---------- water


def _dry(job, ground):
    """Where the map keeps the sea off land that is lower than it, as one point in each hollow, in metres from the origin."""
    points = job.grid.to_grid(job.settings["dry"])
    low, _ = ndimage.label(ground < job.settings["sea"])
    size = (job.extent[2] - job.extent[0]) / ground.shape[1]
    for name, (x, y) in zip(job.settings["dry"], points):
        hollow = low[int((job.extent[3] - y) / size), int((x - job.extent[0]) / size)]
        if not hollow:
            raise SystemExit(f"`dry` in place.json: the ground at {name} is not lower than the sea")
        if any((edge == hollow).any() for edge in (low[0], low[-1], low[:, 0], low[:, -1])):
            raise SystemExit(f"`dry` in place.json: the low ground at {name} goes on to the edge of the place, so it may be the sea")
    return np.round(points - job.origin, 1).tolist()


def _water(job, osm, ground):
    """Lakes and rivers as sheets of triangles, at the heights that the laser found them, and how high the sea is.

    A weir cuts the water in two, and each side has its own height. A lake is flat. A river falls along its length, so it is
    cut into small pieces and every corner has the height of the water around it. Between quays water is flat, even if the
    laser found the tide at two heights.
    """
    sea = {"sea": job.settings["sea"]} if "sea" in job.settings else {}
    if "dry" in job.settings:
        sea["dry"] = _dry(job, ground)
    water = osm.water_levels(job.settings, job.extent) if "water" in job.settings else []
    quays = unary_union(osm.drawn_water(job.settings, job.extent, quays=True)) if water else None
    if not water:
        return {"level": 0, "v": [], "i": [], **sea}
    weirs = [LineString(osm.line(way)) for way in osm.ways if osm.tags[way].get("waterway") == "weir"]
    across = unary_union([_longer(weir, WEIR_ENDS).buffer(WEIR) for weir in weirs])
    tidal = osm.tidal_water(job.settings)
    points, levels, triangles, count = [], [], [], 0
    pools = [(pool, level) for shape, level in water for pool in _polygons(shape.difference(across))]
    everywhere, reach = unary_union([pool for pool, _ in pools]), job.settings.get("water_reach", 0)
    for pool, level in pools:
        height = _Surface(pool, job.extent, ground, level, flat=quays.contains(pool.representative_point()))
        if "tide" in job.settings and pool.intersects(tidal):
            height.middle = job.settings["tide"]
        if reach:  # under the banks, which hide it wherever they are higher
            cut = [_longer(weir, WEIR_ENDS + reach).buffer(WEIR) for weir in weirs]
            others = unary_union([*cut, everywhere.difference(pool.buffer(0.01))])
            pool = max(_polygons(pool.buffer(reach).difference(others)), key=lambda part: part.area)
        for piece in [pool] if height.flat else _squares(pool):
            rings = [np.array(ring.coords)[:-1] for ring in (piece.exterior, *piece.interiors)]
            flat = np.vstack(rings)
            triangles += (earcut.triangulate_float64(flat, np.cumsum([len(r) for r in rings]).astype("u4")) + count).tolist()
            points.append(flat)
            levels.append(height(flat))
            count += len(flat)
    heights = np.concatenate(levels)
    return {
        "level": round(float(np.median(heights)), 2),
        "v": np.round(np.vstack(points) - job.origin, 1).ravel().tolist(),
        "z": np.round(heights, 2).tolist(),
        "i": triangles,
        **_reflections(job, osm, np.vstack(points)),
        **({"colour": job.settings["water_colour"]} if "water_colour" in job.settings else {}),
        **sea,
    }


def _reflections(job, osm, points):
    """Where a channel continues in the tiles, let the painted water show through over the last two squares."""
    selected = job.settings.get("extend_ways", [])
    if not selected:
        return {}
    edge = rectangle(*job.extent).boundary
    ends = [
        edge.intersection(LineString(osm.line(w["osm"])).buffer(w["width"] / 2))
        for w in _named(job.settings)
        if w["osm"] in selected and "width" in w
    ]
    if not ends or all(end.is_empty for end in ends):
        return {}
    from shapely import distance, points as locations

    away = distance(unary_union(ends), locations(points))
    return {"reflection": np.round(np.clip(away / (2 * SQUARE), 0, 1), 3).tolist()}


def _polygons(shape):
    return [part for part in getattr(shape, "geoms", [shape]) if part.geom_type == "Polygon" and part.area > SLIVER]


def _squares(pool):
    west, south, east, north = pool.bounds
    across, up = np.arange(west // SQUARE, east // SQUARE + 1) * SQUARE, np.arange(south // SQUARE, north // SQUARE + 1) * SQUARE
    squares = [rectangle(x, y, x + SQUARE, y + SQUARE) for x in across for y in up]
    return [part for square in squares if square.intersects(pool) for part in _polygons(square.intersection(pool))]


def _longer(line, by):
    """A line with both ends moved out, because a weir is often mapped a little short of the bank."""
    ends = np.array(line.coords)
    out = [ends[0] - ends[1], ends[-1] - ends[-2]]
    return LineString([ends[0] + by * out[0] / np.hypot(*out[0]), *ends[1:-1], ends[-1] + by * out[1] / np.hypot(*out[1])])


class _Surface:
    """How high one stretch of water is. The bank is often inside its outline, so it goes by the lower part of what is there."""

    def __init__(self, pool, box, ground, level=None, flat=False):
        if level is not None:
            self.flat, self.middle = True, level
            return
        found = burn([pool], box, 1) > 0
        row, column = np.nonzero(found if found.any() else burn([pool.buffer(1)], box, 1) > 0)
        self.heights = ground[row, column]
        self.near = cKDTree(np.c_[box[0] + column + 0.5, box[3] - row - 0.5])
        low, self.middle, high = np.percentile(self.heights, [10, 40, 70])
        self.flat = flat or high - low < LEVEL or pool.area < POND

    def __call__(self, points):
        if self.flat:
            return np.full(len(points), self.middle)
        _, nearest = self.near.query(points, k=1)
        groups = self.near.query_ball_point(points, AROUND)
        return np.array([np.percentile(self.heights[g or [n]], 25) for g, n in zip(groups, nearest)])
