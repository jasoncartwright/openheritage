"""Streets and railways as shapes, which the map draws over the ground close up. The painted ground has a point every metre at best, so
in it a road has no edges, and there is no room for a kerb.
"""

import json

import numpy as np
from scipy import ndimage
from shapely import STRtree
from shapely.geometry import LineString, Polygon
from shapely.geometry import box as rectangle
from shapely.ops import substring, unary_union

from . import gardens, tracks
from .ground import ROADS, WIDTHS, _made_of, straightened, surfaces

HARD = "sett", "asphalt"  # what has clear edges. Gravel and earth run into the grass, as in the painted ground
LINED = "trunk", "primary", "secondary", "tertiary"  # roads that usually have a white line down the middle
NARROW = 5.5  # metres. A road that is less wide has no line
PAVEMENT = 1.7  # metres wide
BUILT_UP = 22  # metres from the middle of a street to the buildings beside it
PIECE = 20  # metres of a street that have a pavement, or not, together
ROUND = 2.5  # metres. The radius of the corners where streets meet
CLEAR = 6  # metres before a junction where the white line stops
SQUARE = 150  # metres. Streets are cut into squares of this size, so that each tile of the map draws few points
LAP = 0.2  # metres that the pieces lie over each other, so that no gap shows


def streets(osm, moved, box, without=(), infer_pavements=True, railways=None):
    """The shapes of each hard surface and of the pavements, and the lines down the middle, all on the grid.

    OpenStreetMap seldom says whether a street has a pavement or a line, so both are guesses: a pavement where there are
    buildings beside a street of asphalt, and a line on the wider roads.
    """
    here = rectangle(*box)
    laid = surfaces(osm, moved, railways)
    shapes = {kind: unary_union([s for s in laid[kind] if s.intersects(here)]) for kind in HARD}
    rounded = shapes["asphalt"].buffer(ROUND).buffer(-ROUND)  # fills the corners between streets
    buildings = list(osm.buildings().values())
    tree = STRtree(buildings)
    shapes["asphalt"] = rounded.difference(unary_union([buildings[i] for i in tree.query(rounded, "intersects")]))
    shapes["sett"] = shapes["sett"].difference(shapes["asphalt"])
    beside, lines, joined = [], [], _junctions(osm)
    for way in osm.ways:
        tags = osm.tags[way]
        road = tags.get("highway")
        if road not in ROADS or osm.closed(way) and tags.get("area") == "yes" or tags.get("bridge") or tags.get("tunnel"):
            continue
        surface = _made_of(tags, "asphalt")
        if surface not in HARD:
            continue
        line, wide = LineString(moved.get(way, osm.line(way))), _width(tags)
        if not line.intersects(here):
            continue
        if infer_pavements or tags.get("sidewalk") or tags.get("sidewalk:both"):
            beside += _pavements(tags, line, wide, buildings, tree)
        if surface == "asphalt" and _lined(tags) and wide >= NARROW:
            ends = [CLEAR if osm.ways[way][k] in joined else 0 for k in (0, -1)]
            if line.length > sum(ends) + 10:
                lines.append(_part(line, ends[0], line.length - ends[1]))
    paths = unary_union(beside).difference(unary_union([shapes["asphalt"], shapes["sett"], _water(osm)]))
    shapes["pavement"] = paths.buffer(-0.2).buffer(0.2)  # without slivers
    kept = here.difference(unary_union(list(without)))
    return {kind: shape.intersection(kept) for kind, shape in shapes.items()}, [
        part for line in lines for part in _lines(line.intersection(kept))
    ]


def railways(osm, found, shapes, lines, kept):
    """The ballast of the tracks that `tracks.laid` found, and the lines of their rails and of their sleepers.

    It changes `shapes` and `lines` where they meet. At a level crossing the road is laid between the rails, and hides the
    ballast and the sleepers. Where a road goes under a bank that is carried over it, the tracks hide the road. Platforms are paved.
    """
    over = tracks.bed([track for track in found if track[2]])
    for kind in HARD:
        shapes[kind] = shapes[kind].difference(over)
    lines = [part for line in lines for part in _lines(line.difference(over))]
    hard = unary_union([shapes[kind] for kind in HARD])
    platforms = tracks.platforms(osm).intersection(kept).difference(hard)
    ballast = tracks.bed(found).intersection(kept).difference(unary_union([hard, platforms]))
    shapes["pavement"] = unary_union([shapes["pavement"].difference(ballast), platforms])
    rails, sleepers = (
        [
            (round(tracks.gauge(tags) * 1000), part)
            for line, tags, _ in found
            for part in _lines(line.intersection(kept).difference(hidden))
        ]
        for hidden in (Polygon(), hard)
    )
    return shapes | {"ballast": ballast}, lines, rails, sleepers


def _pavements(tags, line, wide, buildings, tree):
    """Strips along a street, on the sides that OpenStreetMap gives, or on both where there are buildings if it says nothing."""
    said = tags.get("sidewalk") or tags.get("sidewalk:both")
    if said in ("no", "none", "separate") or tags["highway"].startswith("motorway"):
        return
    sides = {"left": [1], "right": [-1]}.get(said, [1, -1])
    pieces = max(1, round(line.length / PIECE))
    known = said in ("left", "right", "both", "yes")
    near = [
        known or len(tree.query(line.interpolate((i + 0.5) / pieces, normalized=True).buffer(BUILT_UP), "intersects")) > 0
        for i in range(pieces)
    ]
    near = ndimage.binary_closing(np.pad(near, 2, mode="edge"), iterations=2)[2:-2]  # a gap between houses still has one
    for i in np.flatnonzero(near):
        part = _part(line, i / pieces * line.length, (i + 1) / pieces * line.length + LAP)
        for side in sides:
            yield part.buffer(side * (wide / 2 + PAVEMENT), single_sided=True)


def _lined(tags):
    """Whether a road has a line down the middle."""
    said = {tags.get("lane_markings"), tags.get("divider")}
    if "no" in said or tags.get("lanes") == "1" or tags.get("oneway") == "yes":
        return False
    return tags["highway"] in LINED or bool(said & {"yes", "dashed_line"})


def _width(tags):
    try:
        return float(tags["width"])
    except (KeyError, ValueError):
        return WIDTHS[tags["highway"]]


def _junctions(osm):
    """The points where more than two pieces of road meet."""
    meet = {}
    for way, nodes in osm.ways.items():
        if osm.tags[way].get("highway") in ROADS:
            for i, node in enumerate(nodes):
                meet[node] = meet.get(node, 0) + (1 if i in (0, len(nodes) - 1) else 2)
    return {node for node, arms in meet.items() if arms > 2}


def _part(line, start, end):
    return substring(line, start, min(end, line.length))


def _water(osm):
    return unary_union(list(osm.water().values()))


def _lines(shape):
    return [part for part in getattr(shape, "geoms", [shape]) if part.geom_type == "LineString" and part.length > 4]


def write(job, osm):
    """Writes roads.json. Returns whether there is one. A place with a photograph of its ground shows its real streets."""
    path = job.out / "roads.json"
    path.unlink(missing_ok=True)
    if (job.downloads / "aerial" / "whole.tif").exists():
        return False
    with np.load(job.work / "laser.npz") as survey:
        moved, found = straightened(osm, survey["brightness"], job.extent), tracks.laid(osm, survey, job.extent)
    laid_out = [garden.outline(osm) for garden in gardens.of(job.place)]  # which has paths of its own
    shapes, lines = streets(osm, moved, job.extent, laid_out, job.settings.get("infer_pavements", True), found)
    kept = rectangle(*job.extent).difference(unary_union(laid_out))
    shapes, lines, rails, sleepers = railways(osm, found, shapes, lines, kept)
    drawn = {kind: _squares(shape, job.extent, job.origin) for kind, shape in shapes.items()}
    if not any(drawn.values()):
        return False
    drawn["lines"] = [_packed(line.simplify(0.05).coords, job.origin) for line in lines]
    for kind, each in (("rails", rails), ("sleepers", sleepers)):  # the gauge in millimetres, and then the line
        drawn[kind] = [[wide, _packed(line.simplify(0.02).coords, job.origin)] for wide, line in each]
    path.write_text(json.dumps(drawn, separators=(",", ":")), encoding="utf-8")
    print(f"  {sum(len(drawn[kind]) for kind in shapes)} pieces of street, {len(lines)} white lines and {len(rails)} tracks")
    return True


def _squares(shape, box, origin):
    """A shape cut into squares. Each piece is a list of rings, the first round the outside and the others round holes."""
    west, south, east, north = box
    found = []
    for x in np.arange(west, east, SQUARE):
        for y in np.arange(south, north, SQUARE):
            part = shape.intersection(rectangle(x, y, x + SQUARE + LAP, y + SQUARE + LAP)).simplify(0.05)
            for piece in getattr(part, "geoms", [part]):
                if piece.geom_type == "Polygon" and piece.area > 0.5:
                    found.append([_packed(ring.coords, origin) for ring in (piece.exterior, *piece.interiors)])
    return found


def _packed(points, origin):
    """Points in whole centimetres from the place's origin, each as the step from the one before."""
    whole = np.round((np.asarray(points) - origin) * 100).astype(int)
    return np.diff(whole, axis=0, prepend=np.zeros((1, 2), int)).ravel().tolist()
