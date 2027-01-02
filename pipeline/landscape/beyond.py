"""The rivers and lakes round a place, as shapes that the map draws past its edge, where the painted ground is only a blur.

They are in the colour of the water inside the place, so that a river runs on with no line across it.
"""

import numpy as np
from shapely import set_precision
from shapely.geometry import box as rectangle
from shapely.ops import unary_union

from .grids import grown
from .osm import Osm

REACH = 6000  # metres past the edge. Further off than that, the haze hides what the painted ground gets wrong
SMALLEST = 1000  # square metres of water that are worth drawing out there
ROUGH = 2  # metres that a bank can be moved to leave out points
HIDDEN = "tunnel", "covered", "intermittent"  # tags of water that can't be seen from above, or often isn't there


def water(job, osm):
    """The water past the edge, as a list of shapes. Each is a list of rings, in whole metres from the origin.

    Inside the edge they have just what the place draws, under its own water, which fades out there. There are none where nothing that
    the place draws reaches its edge, because then nothing meets in a line.
    """
    path, settings = job.downloads / "rivers.json", job.settings
    # By the sea, the drawn sea lies over everything that is as low as it is, and has a colour of its own.
    # And `extend_ways` has another way to go on with a river, for one that is only mapped as a line
    if "sea" in settings or "extend_ways" in settings or not path.exists():
        return []
    place = rectangle(*job.extent)
    drawn = unary_union(osm.drawn_water(settings, job.extent))
    if not drawn.intersects(place.boundary):
        return []
    far, reach = Osm(path, job.grid), rectangle(*grown(job.extent, REACH))
    shapes = [drawn]
    for name, shape in far.water().items():
        shape = shape.intersection(reach).difference(place)
        if shape.area >= SMALLEST and all(far.tags[name].get(tag, "no") == "no" for tag in HIDDEN):
            shapes.append(shape)
    whole = set_precision(unary_union(shapes).simplify(ROUGH), 1)
    parts = [part for part in getattr(whole, "geoms", [whole]) if part.geom_type == "Polygon" and part.area >= 1]
    return [[_numbers(ring, job.origin) for ring in (part.exterior, *part.interiors)] for part in parts]


def _numbers(ring, origin):
    """The corners of a ring, one after another, without the last, which is the first again."""
    return (np.asarray(ring.coords)[:-1] - origin).round().astype(int).ravel().tolist()
