"""Pictures and heights as arrays on a national grid. Row 0 is the north edge.

A box is always (west, south, east, north) in metres, and `size` is how many metres one cell covers.
"""

import base64
from contextlib import ExitStack

import numpy as np
import rasterio
from rasterio.enums import Resampling
from rasterio.features import rasterize
from rasterio.merge import merge
from rasterio.transform import from_origin
from rasterio.vrt import WarpedVRT
from scipy import ndimage

EMPTY = -9999


def mosaic(files, box, size):
    """Survey tiles joined into one grid, with gaps as nan.

    A few tiles don't say which national grid they are on. They are taken to be on the same one as the others.
    """
    with ExitStack() as opened:
        tiles = [opened.enter_context(rasterio.open(file)) for file in sorted(files)]
        if crs := next((tile.crs for tile in tiles if tile.crs), None):
            tiles = [tile if tile.crs else opened.enter_context(WarpedVRT(tile, src_crs=crs, crs=crs)) for tile in tiles]
        grid, _ = merge(tiles, bounds=box, res=size, nodata=EMPTY, resampling=Resampling.bilinear)
    grid = grid[0].astype("f4")
    grid[(grid < -100) | (grid > 65535)] = np.nan
    return grid


def shape_of(box, size):
    return round((box[3] - box[1]) / size), round((box[2] - box[0]) / size)


def filled(grid, reach=2):
    """Gaps filled from what is around them, looking further out each time."""
    if not np.isnan(grid).any() or np.isnan(grid).all():
        return grid
    known = ~np.isnan(grid)
    values, weight = np.where(known, grid, 0), known.astype("f4")
    while reach <= 200:
        near = ndimage.gaussian_filter(weight, reach)
        grid = np.where(np.isnan(grid) & (near > 1e-3), ndimage.gaussian_filter(values, reach) / np.maximum(near, 1e-6), grid)
        if not np.isnan(grid).any():
            return grid
        reach *= 3
    # Further out than that, the nearest height there is. A survey often stops short at sea, where the usual height of the
    # place would stand as a wall.
    return grid[tuple(ndimage.distance_transform_edt(np.isnan(grid), return_indices=True)[1])]


def crop(grid, box, size, to):
    """The part of a grid that covers a smaller box."""
    top, left = round((box[3] - to[3]) / size), round((to[0] - box[0]) / size)
    rows, columns = shape_of(to, size)
    return grid[..., top : top + rows, left : left + columns]


def burn(shapes, box, size):
    """Shapes drawn into a grid as ones, or as their own numbers if they come as (shape, number)."""
    shapes = [s if isinstance(s, tuple) else (s, 1) for s in shapes]
    shapes = [(shape, number) for shape, number in shapes if not shape.is_empty]
    rows, columns = shape_of(box, size)
    if not shapes:
        return np.zeros((rows, columns), "uint8")
    return rasterize(shapes, out_shape=(rows, columns), transform=from_origin(box[0], box[3], size, size), dtype="uint8")


def cells(points, box, size):
    """Row and column of each point, for picking values out of a grid."""
    points = np.asarray(points, float)
    return ((box[3] - points[:, 1]) / size).astype(int), ((points[:, 0] - box[0]) / size).astype(int)


def sample(layers, box, size, x, y):
    """Each layer read at these positions, blending between cells."""
    at = [(box[3] - y) / size - 0.5, (x - box[0]) / size - 0.5]
    return np.stack(
        [
            ndimage.map_coordinates(np.asarray(layer), at, order=1, mode="nearest", output="f4", prefilter=False)
            for layer in layers
        ]
    )


def base64_of(numbers, kind):
    """Whole numbers of one kind as text, for the map to unpack."""
    limit = np.iinfo(kind)
    return base64.b64encode(np.ascontiguousarray(np.round(numbers).clip(limit.min, limit.max).astype(kind)).tobytes()).decode()


def grown(box, by):
    return box[0] - by, box[1] - by, box[2] + by, box[3] + by


def as_bytes(picture):
    """0 to 1 as whole numbers from 0 to 255."""
    return (picture.clip(0, 1) * 255 + 0.5).astype("uint8")


def colour(code):
    """`#rrggbb` as an array that a picture can be multiplied by."""
    return np.array([int(code[i : i + 2], 16) for i in (1, 3, 5)], "f4")[:, None, None] / 255


def noise(shape, blur, seed):
    """Soft random texture with blobs about `blur` cells across."""
    step = max(1, int(blur / 2))
    grid = np.random.default_rng(seed).standard_normal((shape[0] // step + 8, shape[1] // step + 8)).astype("f4")
    grid = ndimage.gaussian_filter(grid, blur / step)
    grid /= grid.std()
    return (ndimage.zoom(grid, step, order=1) if step > 1 else grid)[: shape[0], : shape[1]]
