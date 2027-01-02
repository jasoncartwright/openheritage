"""Where railway tracks lie on the ground, for the painted ground and for the rails that the map draws over it close up."""

import numpy as np
from scipy import ndimage
from shapely.geometry import LineString
from shapely.geometry import box as rectangle
from shapely.ops import substring, unary_union

from .grids import sample

# How wide the ballast of one track is, and how far apart its rails are where OpenStreetMap doesn't say, in metres
BALLAST = {"rail": 3.6, "light_rail": 3.4, "preserved": 3.4, "narrow_gauge": 2.4}
GAUGE = {"narrow_gauge": 0.762}
STANDARD = 1.435
BETWEEN = 1.5  # metres. Tracks whose ballast is this close to each other share one bed
COARSE = 1  # metres to a cell of the survey
STEP = 1  # metres between the points along a bridge where its height is looked at
LOW = 1.5  # metres. Where a bridge stands no higher than this over the ground, the track lies on a bank and not on a span
NOISE = 0.5  # metres. A survey of what stands on the ground is never quite level with it, unlike a map without one
SPAN = 8  # metres of bridge that are left out at least, and of track on a bridge that are drawn at least
LAP = 0.3  # metres that a track on a bridge runs on into the next piece


def laid(osm, survey=None, box=None):
    """The lines of the tracks that lie on the ground, as (line, tags, whether it goes over what it crosses).

    OpenStreetMap often calls the whole approach to a viaduct a bridge, with the banks at its ends. `survey` has the `ground`
    and the `canopy` over `box`, which say which part of it is a bank. Without them every bridge is left out.
    """
    found = []
    for way in osm.ways:
        tags = osm.tags[way]
        if tags.get("railway") not in BALLAST or tags.get("tunnel", "no") != "no":
            continue
        line = LineString(osm.line(way))
        if tags.get("bridge", "no") == "no":
            found.append((line, tags, False))
        elif survey is not None:
            found += [(part, tags, True) for part in _banks(line, survey, box)]
    return found


def _banks(line, survey, box):
    """The parts of a bridge that the survey found to be solid ground."""
    line = line.intersection(rectangle(*box))
    for piece in getattr(line, "geoms", [line]):
        if piece.geom_type != "LineString" or piece.length < SPAN:
            continue
        along = np.linspace(0, piece.length, max(2, round(piece.length / STEP)) + 1)
        x, y = np.array([piece.interpolate(d).coords[0] for d in along]).T
        ground, above = sample((survey["ground"], survey["canopy"]), box, COARSE, x, y)
        if not ((above > 0) & (above < NOISE)).any():
            continue  # nothing measured what stands here, so nothing tells a bank from a span
        top = ground + above
        level = np.interp(along, along[[0, -1]], top[[0, -1]])
        solid = (above < LOW) & (ground > level - LOW) | (ground > level - LOW / 2)  # the second is under a tree
        # A single low or high reading is a mistake, or the parapet of a bridge over the track
        reach = round(SPAN / 2 / STEP)
        solid = ndimage.binary_opening(ndimage.binary_closing(np.pad(solid, reach, mode="edge"), iterations=reach // 2),
                                       iterations=reach // 2)[reach:-reach]  # fmt: skip
        runs, count = ndimage.label(solid)
        for run in range(1, count + 1):
            first, last = np.flatnonzero(runs == run)[[0, -1]]
            if along[last] - along[first] >= SPAN:
                yield substring(piece, max(0, along[first] - LAP), min(piece.length, along[last] + LAP))


def bed(tracks):
    """The ballast under tracks, as one shape."""
    beds = unary_union([line.buffer(BALLAST[tags["railway"]] / 2, cap_style="flat") for line, tags, _ in tracks])
    return beds.buffer(BETWEEN / 2).buffer(-BETWEEN / 2)


def gauge(tags):
    """How far apart the rails are, in metres."""
    try:
        return float(tags["gauge"].split(";")[0]) / 1000
    except (KeyError, ValueError):
        return GAUGE.get(tags["railway"], STANDARD)


def platforms(osm):
    """The platforms of stations in the open air, without the buildings on them."""
    found = [
        osm.area(name)
        for name, tags in osm.tags.items()
        if tags.get("railway") == "platform" and (name[0] == "r" or osm.closed(name)) and not _underground(tags)
    ]
    return unary_union(found).difference(unary_union(list(osm.buildings().values())))


def _underground(tags):
    return tags.get("tunnel", "no") != "no" or tags.get("location") == "underground" or tags.get("layer", "0").startswith("-")
