"""Takes pictures of a whole place from every side, along its edges and its coast, and from close to the ground.

`beside` looks at one thing at a time. A wall of sea a hundred metres high once went live because nobody had looked at the
coast behind the things.
"""

import math
import os
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from scipy import ndimage

from .build import BUILD, build
from .camera import FILES, cut, from_the_web, pictures
from .landscape import jumps
from .place import PLACES, Place
from .shapes import Problem

AROUND = BUILD / "around"
SIDES = {"north": (0, 1), "east": (1, 0), "south": (0, -1), "west": (-1, 0)}
ANGLE = 45  # degrees that a picture shows from bottom to top
# The map leaves out the ground at the camera's feet if it looks from too low, too level or at something too far off
PITCH = 78  # degrees from straight down, at most
NEAR = 6  # metres above the ground, for pictures from close to it
AHEAD = 60  # metres to what such a picture looks at. What is beyond is in it too
SIZE = 1000, 560  # pixels of each picture. Four go on a sheet
WINDOW = 1000, 760  # smaller than usual, because there are so many
WAIT = 900  # seconds. The first can take minutes for a place with a great many stones or trees
BROWSERS = max(1, (os.cpu_count() or 2) - 1)  # at the same time
COASTS, STEEPS = 4, 4  # how many places to look at
SHORE = 0.5  # metres. Ground lower than this, where there is sea from space, is taken for sea


def around(slug, live=False):
    """Write sheets of four pictures. Returns where they are, what is in each, and what is wrong with the heights."""
    place = Place(PLACES / slug)
    with tempfile.TemporaryDirectory() as downloaded:
        folder = BUILD / slug / "landscape"
        if live:
            folder = Path(downloaded)
            for name in ("ground.png", "ground-around.png"):
                (folder / name).write_bytes(from_the_web(f"{FILES}/place/{slug}/landscape/{name}")[0])
        elif not (folder / "ground.png").exists():
            raise Problem(f"Make the ground of {slug} first, with: python3 -m pipeline landscape {slug} --no-photos")
        ground, space = (jumps.read(folder / name) for name in ("ground.png", "ground-around.png"))
    extent = place.settings["extent"]
    wrong = jumps.wrong(place, ground, space)
    groups = views(place, ground, space, extent)
    out = AROUND / (f"{slug}-live" if live else slug)
    out.mkdir(parents=True, exist_ok=True)
    for old in out.glob("*.jpg"):
        old.unlink()
    if not live:
        build(slug)

    def sheet(name):  # each in a browser of its own, because one browser draws on one core
        shots = pictures(slug, [shot for _, shot in groups[name]], live=live, window=WINDOW, wait=WAIT, built=True)
        return _sheet(out, name, groups[name], shots)

    with ThreadPoolExecutor(BROWSERS) as browsers:
        return list(browsers.map(sheet, groups)), wrong


def _sheet(out, name, group, shots):
    from PIL import Image

    wide, high = SIZE
    page = Image.new("RGB", (wide * 2 + 10, (high + 10) * math.ceil(len(group) / 2) - 10), "white")
    for number in range(len(group)):
        picture = cut(next(shots), *SIZE).resize(SIZE, Image.Resampling.LANCZOS)
        page.paste(picture, ((wide + 10) * (number % 2), (high + 10) * (number // 2)))
    path = out / f"{name}.jpg"
    page.save(path, quality=88)
    return path, [words for words, _ in group]


def views(place, ground, space, extent):
    """What to take a picture of, in groups of up to four, each with a few words that say what it is."""
    west, south, east, north = extent
    middle, half = ((west + east) / 2, (south + north) / 2), ((east - west) / 2, (north - south) / 2)
    height = lambda x, y: float(ground[_cell((x, y), extent, ground.shape)])  # noqa: E731

    def look(eye, at, up):
        level = height(*eye) + up - math.dist(eye, at) / math.tan(math.radians(PITCH))
        return {
            "eye": place.grid.to_lonlat(eye),
            "at": [*place.grid.to_lonlat(at), min(height(*at), level)],
            "ground": height(*at),
            "up": up,
            "angle": ANGLE,
        }

    level = place.settings.get("sea", 0)
    across = math.cos(math.radians(place.grid.to_lonlat(middle)[1])) * 78271.5 * 1100  # metres in 1100 pixels at zoom 0
    whole = {"center": place.grid.to_lonlat(middle), "zoom": math.log2(across / (2 * max(half))), "pitch": 60}
    groups = {"above": [], "edges": [], "outwards": []}
    for name, (x, y) in SIDES.items():
        side = middle[0] + x * half[0], middle[1] + y * half[1]
        away = min(300, max(half))
        groups["above"].append((f"the whole place, looking {name}", {"view": whole | {"bearing": _bearing(x, y)}}))
        outside = side[0] + x * away, side[1] + y * away
        groups["edges"].append((f"the {name} edge, from outside it", look(outside, side, 60)))
        groups["outwards"].append((f"from the middle, looking {name}", look(middle, _towards(middle, side, AHEAD), NEAR)))
    if coast := [(_shore(height, land, sea, level), sea) for land, sea in _coast(ground, space, extent)]:
        groups["coast from the sea"] = [
            (f"the coast at {_words(place, land)}, from the sea", look(sea, land, 15)) for land, sea in coast
        ]
        groups["coast from the land"] = [
            (f"the shore at {_words(place, land)}, from the land", look(_towards(land, sea, -AHEAD), land, 20))
            for land, sea in coast
        ]
    if steepest := _steepest(ground, extent):  # there is none in a flat place, such as a fen
        groups["steepest"] = [
            # From as high as its top, because the map can't look up
            (f"the steepest ground, at {_words(place, at)}", look(eye, at, max(10, height(*at) + 20 - height(*eye))))
            for at, eye in steepest
        ]
    return groups


def _towards(start, end, metres):
    """The point so many metres from the start on the way to the end, or on the other side of the start if it is below 0."""
    share = metres / math.dist(start, end)
    return tuple(a + (b - a) * share for a, b in zip(start, end))


def _bearing(x, y):
    return round(math.degrees(math.atan2(x, y))) % 360


def _words(place, at):
    longitude, latitude = place.grid.to_lonlat(at)
    return f"{latitude:.4f}, {longitude:.4f}"


def _cell(at, extent, shape):
    row, column = int((extent[3] - at[1]) / jumps.FINE), int((at[0] - extent[0]) / jumps.FINE)
    return min(max(row, 0), shape[0] - 1), min(max(column, 0), shape[1] - 1)


def _coast(ground, space, extent):
    """Points spread along the shore, each with one out at sea from it. The sea is where space sees it, whatever ours says."""
    edge, (rows, columns) = jumps.AROUND // jumps.CELL, (length // jumps.EACH for length in ground.shape)
    near = space[edge - 1 : edge + rows + 1, edge - 1 : edge + columns + 1]
    sea = near < jumps.SEA
    open_sea = ndimage.minimum_filter(sea, 3)  # a pond or a dock isn't the coast
    shore = (~sea & ndimage.maximum_filter(open_sea, 5))[1:-1, 1:-1]
    found = np.argwhere(shore)
    if not len(found):
        return []
    distance, nearest = ndimage.distance_transform_edt(~open_sea, return_indices=True)
    results = []
    for row, column in _spread(found, COASTS):
        out_row, out_column = nearest[:, row + 1, column + 1] - 1
        results.append(tuple(_middle_of(r, c, extent) for r, c in ((row, column), (out_row, out_column))))
    return results


def _shore(height, land, sea, level):
    """Where our own ground comes out of the sea, on the way in from a point at sea. From space, that is only known to 100 metres."""
    for metres in range(4, int(math.dist(land, sea)) + 200, 4):
        at = _towards(sea, land, metres)
        if height(*at) > level + 1:
            return at
    return land


def _middle_of(row, column, extent):
    return extent[0] + (column + 0.5) * jumps.CELL, extent[3] - (row + 0.5) * jumps.CELL


def _steepest(ground, extent):
    """The steepest places, far from each other, each with a point below it to look from."""
    down, across = np.gradient(ndimage.uniform_filter(ground, 5), jumps.FINE)
    slope = np.hypot(down, across)
    far, results = max(ground.shape) // 6, []
    for _ in range(STEEPS):
        row, column = np.unravel_index(slope.argmax(), slope.shape)
        steep = slope[row, column]
        if steep < 0.3:
            break
        at = extent[0] + column * jumps.FINE, extent[3] - row * jumps.FINE
        results.append((at, (at[0] - across[row, column] / steep * 120, at[1] + down[row, column] / steep * 120)))
        slope[max(0, row - far) : row + far, max(0, column - far) : column + far] = 0
    return results


def _spread(points, count):
    """A few of many points, as far from each other as they can be."""
    chosen = [points[0]]
    while len(chosen) < min(count, len(points)):
        away = np.min([((points - each) ** 2).sum(1) for each in chosen], 0)
        if not away.max():
            break
        chosen.append(points[away.argmax()])
    return chosen
