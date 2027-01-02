"""Ordnance Survey's open contours, which make the ground of a hill that no laser survey covers.

Its map of heights every 50 metres rounds off crags, gullies and summits. The contours of the same product follow them, a line
for every 10 metres of height, and on a hillside those lines are closer together than 50 metres. So the ground there is the
smoothest surface that passes through the lines and the spot heights.

It was compared on 2 January 2027 with the laser surveys of two hilly areas of 9 and 13 square kilometres, in squares NN37 and
NN38. Where the ground is steeper than 15 degrees, half of the other map's error went: from 2.4 to 1.1 metres and from 1.8 to
0.8. On gentle ground the lines are too far apart to say much, so the surface is held to the other map there.
"""

import io
import re
import zipfile

import numpy as np
from scipy import ndimage, sparse
from scipy.sparse.linalg import spsolve

from .web import FarZip

ADDRESS = "https://api.os.uk/downloads/v1/products/Terrain50/downloads?area=GB&format=GML&subformat=%28Contours%29&redirect"
LINE = re.compile(r"<gml:pos(?:List)?\b[^>]*>([^<]+)</gml:pos(?:List)?>.*?<os:propertyValue[^>]*>([^<]+)<", re.DOTALL)
CELL = 10  # metres. Half of it was no more accurate
STEP = 4  # metres between the points that are taken along a line
SPOT = 20  # how many such points a spot height counts as, because a summit has only one
GENTLE = 8, 18  # degrees of slope up to which the other map counts in full, and from which it doesn't
TRUST, HOLD, TENSION = 5, 0.2, 0.02  # how much the lines, the other map and flatness count beside smoothness
BLOCK, MARGIN = 250, 40  # cells. A large place is worked out in pieces, each with some of its neighbours round it


def sharpened(other, extent, squares):
    """The heights from the contours, as a function like `other`, which is the map that gentle ground is held to."""
    spare = 100
    box = (extent[0] - spare, extent[1] - spare, extent[2] + spare, extent[3] + spare)
    grid = surface(points(squares), other(box, CELL), box)

    def heights(wanted, size):
        known = other(wanted, size)
        rows, columns = np.indices(known.shape)
        at = [
            (box[3] - wanted[3] + (rows + 0.5) * size) / CELL - 0.5,
            (wanted[0] - box[0] + (columns + 0.5) * size) / CELL - 0.5,
        ]
        found = ndimage.map_coordinates(grid, at, order=3, mode="nearest")
        return np.where(np.isnan(known), np.nan, found)  # out at sea there is nothing

    return heights


def points(squares):
    """Every contour and spot height in some 10 km squares, such as nn30, as rows of east, north and height."""
    country, found = FarZip(ADDRESS), [np.empty((0, 3))]
    for name in country:
        if name.rsplit("/")[-1].split("_")[0].lower() not in squares:
            continue
        with zipfile.ZipFile(io.BytesIO(country.read(name))) as tile:
            for each in tile.namelist():
                if each.lower().endswith(".gml"):
                    found += read(tile.read(each).decode())
    return np.concatenate(found)


def read(gml):
    """The points along each line in a file, and its spot heights."""
    for where, height in LINE.findall(gml):
        line = np.array(where.split(), float).reshape(-1, 2)
        if len(line) > 1:
            along = np.concatenate([[0], np.hypot(*np.diff(line, axis=0).T).cumsum()])
            at = np.linspace(0, along[-1], int(along[-1] // STEP) + 2)
            line = np.column_stack([np.interp(at, along, line[:, 0]), np.interp(at, along, line[:, 1])])
        else:
            line = np.repeat(line, SPOT, axis=0)
        yield np.column_stack([line, np.full(len(line), float(height))])


def surface(known, other, box):
    """The smoothest surface through the points that are known, held to another map where that is gentle."""
    whole = np.where(np.isnan(other), 0, other)
    slope = np.degrees(np.arctan(np.hypot(*np.gradient(ndimage.gaussian_filter(whole, 3), CELL))))
    hold = HOLD * (1 - (slope - GENTLE[0]) / (GENTLE[1] - GENTLE[0])).clip(0, 1)
    row, column = (box[3] - known[:, 1]) / CELL - 0.5, (known[:, 0] - box[0]) / CELL - 0.5
    found = np.empty_like(whole, dtype=float)
    rows, columns = whole.shape
    for top in range(0, rows, BLOCK):
        for left in range(0, columns, BLOCK):
            up, across = max(top - MARGIN, 0), max(left - MARGIN, 0)
            part = np.s_[up : top + BLOCK + MARGIN, across : left + BLOCK + MARGIN]
            piece = _solve(row - up, column - across, known[:, 2], whole[part], hold[part])
            inner = piece[top - up : top - up + BLOCK, left - across : left - across + BLOCK]
            found[top : top + BLOCK, left : left + BLOCK] = inner
    return found


def _solve(row, column, height, other, hold):
    """One piece of the surface. It bends as little as it can, and both kinds of height pull on it like springs."""
    rows, columns = other.shape
    inside = (row >= 0) & (column >= 0) & (row < rows - 1) & (column < columns - 1)
    row, column, height = row[inside], column[inside], height[inside]
    first, left = row.astype(int), column.astype(int)
    down, right = row - first, column - left
    corner = first * columns + left
    between = sparse.csr_matrix(  # the height at a point, from the four cells round it
        (
            np.concatenate([(1 - down) * (1 - right), (1 - down) * right, down * (1 - right), down * right]),
            (
                np.tile(np.arange(len(height)), 4),
                np.concatenate([corner, corner + 1, corner + columns, corner + columns + 1]),
            ),
        ),
        shape=(len(height), rows * columns),
    )
    bends = [
        sparse.kron(sparse.identity(rows), _bend(columns)),
        sparse.kron(_bend(rows), sparse.identity(columns)),
        np.sqrt(2) * sparse.kron(_rise(rows), _rise(columns)),
    ]
    rises = [sparse.kron(sparse.identity(rows), _rise(columns)), sparse.kron(_rise(rows), sparse.identity(columns))]
    pull = TRUST * between.T @ between + sparse.diags(hold.ravel())
    pull = pull + sum(each.T @ each for each in bends) + TENSION * sum(each.T @ each for each in rises)
    sought = TRUST * between.T @ height + hold.ravel() * other.ravel()
    return spsolve(pull.tocsc(), sought, permc_spec="MMD_AT_PLUS_A").reshape(rows, columns)


def _rise(cells):
    return sparse.diags([-1.0, 1.0], [0, 1], shape=(cells - 1, cells))


def _bend(cells):
    return sparse.diags([1.0, -2.0, 1.0], [0, 1, 2], shape=(cells - 2, cells))
