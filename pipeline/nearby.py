"""Makes a place's buildings simpler, for the map of another place close by.

From hundreds of metres away nobody can see a door handle, but everything that is drawn takes time to send and memory to hold.
So corners that are close together become one, and what has shrunk to nothing is left out.
"""

import numpy as np

CELL = 0.4  # metres. Corners of one thing in the same cube of this size become one
SPECK = 0.7  # metres. A loose piece that is smaller than this in every direction is left out


def simpler(points, uvs, materials, features):
    """The same lists as they came, with fewer triangles."""
    if not len(points):
        return points, uvs, materials, features
    corners = points.reshape(-1, 3)
    cubes = np.floor((corners - corners.min(0)) / CELL).astype("i8")
    # A roof and the wall below it can be in the same cube, and must still meet there, so only the feature keeps them apart
    _, place = np.unique(np.column_stack([np.repeat(features, 3), cubes]), axis=0, return_inverse=True)
    place = place.ravel()
    size = np.bincount(place)
    middles = np.column_stack([np.bincount(place, corners[:, axis]) / size for axis in range(3)])
    sides = place.reshape(-1, 3)
    kept = (sides[:, 0] != sides[:, 1]) & (sides[:, 1] != sides[:, 2]) & (sides[:, 2] != sides[:, 0])
    kept &= ~_specks(sides, middles)
    # Of several that are in the same place now, the last is the one that showed
    rows = np.flatnonzero(kept)[::-1]
    _, last = np.unique(np.sort(sides[rows], 1), axis=0, return_index=True)
    rows = np.sort(rows[last])
    points, materials = middles[sides[rows]], materials[rows]
    return points, _evened(points, sides[rows], uvs[rows], materials), materials, features[rows]


def _evened(points, sides, uvs, materials):
    """One texture position for the corners that have come together, if they are on one surface and nearly had the same.

    The map then holds that corner once for all the triangles round it.
    """
    across = np.cross(points[:, 1] - points[:, 0], points[:, 2] - points[:, 0])
    facing = np.round(across / np.maximum(np.linalg.norm(across, axis=1, keepdims=True), 1e-12) * 2)
    each = uvs.reshape(-1, 2)
    alike = np.column_stack([sides.ravel(), np.repeat(materials, 3), np.repeat(facing, 3, 0), np.round(each / (2 * CELL))])
    _, group = np.unique(alike, axis=0, return_inverse=True)
    group = group.ravel()
    size = np.bincount(group)
    return np.column_stack([np.bincount(group, each[:, k]) / size for k in (0, 1)])[group].reshape(-1, 3, 2)


def _specks(sides, middles):
    """Which triangles are in a piece that touches nothing else and is very small."""
    piece = np.arange(len(middles))
    while True:  # every corner takes the lowest number of those it is joined to, until none changes
        lowest = piece[sides].min(1)
        following = piece.copy()
        for side in sides.T:
            np.minimum.at(following, side, lowest)
        following = following[following]
        if (following == piece).all():
            break
        piece = following
    low, high = np.full(middles.shape, np.inf), np.full(middles.shape, -np.inf)
    np.minimum.at(low, piece, middles)
    np.maximum.at(high, piece, middles)
    return ((high - low).max(1) < SPECK)[piece[sides[:, 0]]]
