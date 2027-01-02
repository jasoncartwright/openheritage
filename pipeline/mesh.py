"""Turns simple shapes into triangles, for what was measured by laser. Buildings drawn by hand are in OpenSCAD.

Every shape is drawn in the building's own frame: metres, x and y along the
ground, z up. `frame` says where that frame sits and which way it is turned.
Each triangle remembers its material and the feature (building, hedge, bench)
it belongs to.
"""

from math import atan2, pi

import mapbox_earcut as earcut
import numpy as np
from shapely.geometry import Polygon
from shapely.geometry import box as rectangle
from shapely.geometry.polygon import orient

from .houses import SASH

PROUD = 0.04  # metres that a flat window stands in front of its wall, so that the two don't flicker
RENDERED = "render", "white-render"
FOOTING = 0.8  # walls start this far below the ground, so no gap shows on a slope


def polygons(shape):
    """The separate polygons in a shapely result, wound counter-clockwise."""
    for part in getattr(shape, "geoms", [shape]):
        if part.geom_type == "Polygon" and not part.is_empty:
            yield orient(part)


def rings(polygon):
    return [list(polygon.exterior.coords)[:-1]] + [list(hole.coords)[:-1] for hole in polygon.interiors]


class Mesh:
    def __init__(self, origin, materials):
        self.origin = np.array([*origin, 0.0])
        self.material_index = {name: i for i, name in enumerate(materials)}
        self.points, self.uvs, self.materials, self.features = [], [], [], []
        self.normals = {}  # for the triangles of a rounded shape, the way its surface faces at each corner
        self.pictures = []  # the photographs wrapped round scans. Their triangles have the material numbers after all the others
        self.ids = []
        self.clocks = []  # the dials whose hands the map turns, and which features those are
        self.movements = []  # what moves at the press of a button, and which features that is
        self.blocks = None  # the blocks of a joined building, see `hidden`
        self.block = 0
        self.door = None  # the material of a door that the next long wall with windows gets
        self.windows = SASH  # what the windows of measured buildings are like
        self.plain = False  # draw only what shows from a distance: flat windows, and no sills, gutters or chimney shoulders
        self.looks = {}  # the material to draw in place of another, where a place has a stone of its own
        self.stack = "brick"  # what chimneys are built of, unless they say
        self.frame(*origin, 0.0, 0.0)

    # Where things go

    def feature(self, name):
        self.ids.append(name)

    def frame(self, x, y, z, degrees):
        a = np.radians(degrees)
        self.offset = np.array([x, y, z]) - self.origin
        self.turn = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1.0]])

    def turned(self, degrees):
        """A context in which everything is turned within the current frame."""
        return _Turned(self, degrees)

    # Triangles

    def face(self, points, material, uv=None, normals=None):
        """A flat convex polygon, counter-clockwise seen from outside. `normals` make it look like a piece of a curve."""
        p = np.asarray(points, float)
        steps = p - p[np.arange(len(p)) - 1]
        keep = np.sqrt((steps * steps).sum(1)) > 1e-5
        if not keep.all():
            p = p[keep]
            uv = None if uv is None else np.asarray(uv, float)[keep]
        if len(p) < 3:
            return
        if uv is None:
            uv = flat_uv(p) if normals is None else curved_uv(p, normals)
        uv = np.asarray(uv, float)
        world = p @ self.turn.T + self.offset
        if normals is not None:
            self.normals[len(self.materials)] = np.asarray(normals, float) @ self.turn.T
        for i in range(1, len(p) - 1):
            self.points += [world[0], world[i], world[i + 1]]
            self.uvs += [uv[0], uv[i], uv[i + 1]]
            self.materials.append(self.material_index[self.looks.get(material, material)])
            self.features.append(len(self.ids) - 1)

    def triangles(self, points, materials, uvs):
        """Many triangles at once, each drawn as `face` would draw it. `uvs` has None for those with no texture positions.

        A drawing can have a hundred thousand, and one at a time they take longer than everything else together.
        """
        p = np.asarray(points, float).reshape(-1, 3, 3)
        steps = p - p[:, [2, 0, 1]]
        keep = np.flatnonzero((np.sqrt((steps * steps).sum(2)) > 1e-5).all(1))
        p = p[keep]
        uv = flat_uvs(p)
        for i, number in enumerate(keep):
            if uvs[number] is not None:
                uv[i] = uvs[number]
        self.points += list((p @ self.turn.T + self.offset).reshape(-1, 3))
        self.uvs += list(uv.reshape(-1, 2))
        self.materials += [self.material_index[self.looks.get(materials[i], materials[i])] for i in keep]
        self.features += [len(self.ids) - 1] * len(keep)

    def scan(self, points, uvs, picture):
        """Every triangle of a scan, with the photograph that is wrapped round it."""
        self.points += list((points @ self.turn.T + self.offset).reshape(-1, 3))
        self.uvs += list(uvs.reshape(-1, 2))
        self.materials += [len(self.material_index) + len(self.pictures)] * len(points)
        self.features += [len(self.ids) - 1] * len(points)
        self.pictures.append(picture)

    def sheet(self, outlines, at, material, uv=None):
        """A flat polygon with holes, given as (u, z) outlines. `at` turns (u, z) into a point."""
        corners = np.vstack([np.asarray(o, float) for o in outlines])
        ends = np.cumsum([len(o) for o in outlines]).astype("uint32")
        for triangle in earcut.triangulate_float64(corners, ends).reshape(-1, 3):
            t = corners[triangle]
            area = np.linalg.det([t[1] - t[0], t[2] - t[0]])
            if abs(area) < 1e-7:
                continue
            if area < 0:
                t = t[::-1]
            self.face([at(*c) for c in t], material, [uv(*c) if uv else tuple(c) for c in t])

    def lid(self, outline, z, material):
        corners = np.array(outline, float)
        for triangle in earcut.triangulate_float64(corners, np.array([len(corners)], "uint32")).reshape(-1, 3):
            t = corners[triangle]
            if np.linalg.det([t[1] - t[0], t[2] - t[0]]) < 0:
                t = t[::-1]
            self.face([(*c, z) for c in t], material)

    # Walls

    def panel(self, a, b, z0, z1, material, openings=()):
        """A wall from a to b, its outside on the right, with real openings cut through it."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        length = np.hypot(*(b - a))
        along = (b - a) / length
        (ax, ay), (east, north) = a.tolist(), along.tolist()

        def at(u, z, proud=0.0):  # written out, because this runs for every corner of every window
            return ax + east * u + north * proud, ay + north * u - east * proud, z

        outline = [(0, z0), (length, z0), (length, z1), (0, z1)]
        self.sheet([outline] + [o["outline"][::-1] for o in openings], at, material)
        for o in openings:
            self._opening(o, at, material)
        return at

    def _opening(self, o, at, material):
        edge = np.asarray(o["outline"], float)
        depth = o.get("depth", 0.12)
        for p, q in zip(edge, np.roll(edge, -1, 0)):
            if np.hypot(*(q - p)) >= 1e-4:
                self.face([at(*p), at(*q), at(*q, -depth), at(*p, -depth)], o.get("reveal", material))
        low, high = edge.min(0), edge.max(0)
        if o.get("back"):  # the picture is stretched once over the whole opening
            self.sheet(
                [edge], lambda u, z: at(u, z, -depth), o["back"], lambda u, z: tuple((np.array([u, z]) - low) / (high - low))
            )
        if o.get("ring"):
            self._ring(edge, low, high, at, **o["ring"])
        if o.get("sill"):
            self._sill(low, high, depth, at, **o["sill"])

    def _ring(self, edge, low, high, at, width, material, proud):
        """The raised surround of an opening, down to its foot."""
        clip = rectangle(low[0] - width - 1, low[1], high[0] + width + 1, high[1] + width + 1)
        hole = Polygon(edge)
        surround = hole.buffer(width, join_style=2, mitre_limit=2.5).intersection(clip).difference(hole.buffer(1e-6))
        for part in polygons(surround):
            outlines = rings(part)
            self.sheet(outlines, lambda u, z: at(u, z, proud), material)
            for outline in outlines:
                for p, q in zip(outline, outline[1:] + outline[:1]):
                    self.face([at(*p), at(*q), at(*q, proud), at(*p, proud)], material)

    def _sill(self, low, high, depth, at, material, proud):
        u0, u1, z1 = low[0] - 0.09, high[0] + 0.09, low[1]
        z0 = z1 - 0.12
        self.face([at(u0, z0, proud), at(u1, z0, proud), at(u1, z1, proud), at(u0, z1, proud)], material)
        self.face([at(u0, z1, proud), at(u1, z1, proud), at(u1, z1, -depth), at(u0, z1, -depth)], material)
        self.face([at(u0, z0), at(u1, z0), at(u1, z0, proud), at(u0, z0, proud)], material)
        self.face([at(u0, z0), at(u0, z0, proud), at(u0, z1, proud), at(u0, z1)], material)
        self.face([at(u1, z0, proud), at(u1, z0), at(u1, z1), at(u1, z1, proud)], material)

    def wall(self, a, b, z0, z1, material, windows=None, bay=3.2, storey=2.95):
        """A plain wall, or one with rows of windows. Parts hidden behind a joined block are left out."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        length = np.hypot(*(b - a))
        if length < 0.05 or z1 - z0 < 0.02:
            return
        covered = self.hidden(a, b)
        if not covered:
            self._wall(a, b, z0, z1, material, windows, bay, storey)
            return
        cuts = sorted({0.0, length, *(u for h in covered for u in h[:2])})
        pieces = []
        for u0, u1 in zip(cuts, cuts[1:]):
            if u1 - u0 < 0.02:
                continue
            middle = (u0 + u1) / 2
            foot = max([z0] + [top for start, end, top in covered if start <= middle <= end])
            if pieces and abs(pieces[-1][2] - foot) < 0.05:
                pieces[-1][1] = u1
            else:
                pieces.append([u0, u1, foot])
        along = (b - a) / length
        for u0, u1, foot in pieces:
            if z1 - foot > 0.05:
                whole = foot <= z0
                start = foot if whole else foot - 0.05
                self._wall(a + along * u0, a + along * u1, start, z1, material, windows if whole else None, bay, storey)

    def _wall(self, a, b, z0, z1, material, windows, bay, storey):
        length = np.hypot(*(b - a))
        ground = z0 + FOOTING
        if not windows or length <= 1.9 or z1 - ground <= 1.9:
            uv = [(0, z0), (length, z0), (length, z1), (0, z1)]
            self.face([(*a, z0), (*b, z0), (*b, z1), (*a, z1)], material, uv)
            return
        openings = self._windows(length, ground, z1, material, windows, bay, storey)
        if self.plain:
            self.face([(*a, z0), (*b, z0), (*b, z1), (*a, z1)], material, [(0, z0), (length, z0), (length, z1), (0, z1)])
            along, whole = (b - a) / length, [(0, 0), (1, 0), (1, 1), (0, 1)]
            out = np.array([along[1], -along[0]]) * PROUD
            for o in openings:
                self.face([(*(a + along * u + out), z) for u, z in o["outline"]], o["back"], whole)
            return
        at = self.panel(a, b, z0, z1, material, openings)
        for o in openings:
            if "head" in o:
                (u0, _), (u1, top) = np.min(o["outline"], 0), np.max(o["outline"], 0)
                head = [at(u0 - 0.03, top, 0.012), at(u1 + 0.03, top, 0.012)]
                head += [at(u1 + 0.14, top + 0.27, 0.012), at(u0 - 0.14, top + 0.27, 0.012)]
                self.face(head, o["head"], [(0, 0), (1, 0), (1, 1), (0, 1)])

    def _windows(self, length, ground, top, material, style, bay, storey):
        """Evenly spaced windows. `brick` and `stone` name the lintel; `framed` has a stone surround."""
        like = self.windows
        columns = max(1, round(length / (bay if like is SASH else like.bay)))
        rows = max(1, round((top - ground) / storey))
        across, up = length / columns, (top - ground) / rows
        framed = style == "framed"
        width = min(1.25 if framed and like is SASH else like.width, across * like.share)
        door, painted = -1, self.door
        if self.door and columns >= 2 and length > 5:
            door, self.door = columns // 2, None
        openings = []
        for row in range(rows):
            share = 0.56 if row == 0 or rows == 1 else 0.46 if row == rows - 1 else 0.54
            height = min(2.3 if framed and like is SASH else like.height, up * share)
            sill = ground + row * up + (up - height) * (0.46 if row == 0 else 0.42)
            for column in range(columns):
                centre = (column + 0.5) * across
                if row == 0 and column == door:
                    openings.append(
                        {
                            "outline": _opening_at(centre, 1.0, ground + 0.12, ground + 2.15),
                            "depth": 0.16,
                            "back": painted,
                            "ring": {"width": 0.09, "material": "cream-paint", "proud": 0.03},
                        }
                    )
                    continue
                window = {
                    "outline": _opening_at(centre, width, sill, sill + height),
                    "depth": 0.11,
                    "back": like.material,
                    "reveal": material,
                    "sill": {"material": "ashlar", "proud": 0.07},
                }
                if not like.head:
                    pass
                elif framed:
                    window["ring"] = {"width": 0.14, "material": "ashlar", "proud": 0.05}
                else:
                    window["head"] = "brick-lintel" if style == "brick" else "ashlar"
                openings.append(window)
        return openings

    def hidden(self, a, b):
        """Stretches of the wall a-b that a joined block covers: (from, to, up to this height)."""
        if not self.blocks:
            return []
        length = np.hypot(*(np.asarray(b) - np.asarray(a)))
        a, b = (self._in_building(p) for p in (a, b))
        near = 0.07
        found = []
        for i, (x0, y0, x1, y1, top) in enumerate(self.blocks):
            if i == self.block:
                continue
            t0, t1, inside, on_edge = 0.0, 1.0, True, False
            for axis, (low, high) in enumerate(((x0 - near, x1 + near), (y0 - near, y1 + near))):
                step = b[axis] - a[axis]
                if abs(step) < 0.02:
                    inside = inside and low <= a[axis] <= high
                    on_edge = on_edge or min(a[axis] - low, high - a[axis]) < 2 * near
                else:
                    enter, leave = sorted(((low - a[axis]) / step, (high - a[axis]) / step))
                    t0, t1 = max(t0, enter), min(t1, leave)
            # where two blocks share a wall line, only the first one draws it
            if inside and (t1 - t0) * length > 0.3 and (not on_edge or i < self.block):
                u0, u1 = t0 * length, t1 * length
                found.append((0.0 if u0 < 0.15 else u0, length if u1 > length - 0.15 else u1, top))
        return found

    def _in_building(self, p):
        world = self.turn @ np.array([*p, 0.0]) + self.offset
        turn, offset = self.building
        return (np.linalg.inv(turn) @ (world - offset))[:2]

    def gable_end(self, a, b, outline, material):
        """The part of an end wall under the roof slope, as (u, z) corners from a to b."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        along = (b - a) / np.hypot(*(b - a))
        shape = Polygon(outline).buffer(0)
        for u0, u1, top in self.hidden(a, b):
            shape = shape.difference(rectangle(u0, -99, u1, top))
        for part in polygons(shape):
            if part.area >= 0.01:
                self.sheet(rings(part), lambda u, z: (*(a + along * u), z), material)

    # Blocks and roofs

    def prism(self, outline, z0, z1, material, top="lead", windows=None, bay=3.2, storey=2.95):
        """An outline pulled up from z0 to z1. `top` is None for an open one."""
        outline = [tuple(p) for p in outline]
        if not Polygon(outline).exterior.is_ccw:
            outline = outline[::-1]
        for a, b in zip(outline, outline[1:] + outline[:1]):
            self.wall(a, b, z0, z1, material, windows, bay, storey)
        if top:
            self.lid(outline, z1, top)

    def box(self, x0, y0, x1, y1, z0, z1, material, top=None, windows=None, bay=3.2, storey=2.95):
        self.prism([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], z0, z1, material, top or material, windows, bay, storey)

    def house(
        self, x0, y0, x1, y1, z0, eaves, ridge, walls, roof, windows=None, along="x", overhang=0.3, hip=0.0, bay=3.2, storey=2.95
    ):
        """Four walls under a gabled roof. `hip` pulls the ridge in by that much at each end."""
        if along == "y":
            with self.turned(90):
                self.house(y0, -x1, y1, -x0, z0, eaves, ridge, walls, roof, windows, "x", overhang, hip, bay, storey)
            return
        for a, b in (((x0, y0), (x1, y0)), ((x1, y1), (x0, y1)), ((x1, y0), (x1, y1)), ((x0, y1), (x0, y0))):
            blank = a[0] == b[0] and not self.windows.ends and y1 - y0 < x1 - x0
            self.wall(a, b, z0, eaves, walls, None if blank else windows, bay, storey)
        middle, half = (y0 + y1) / 2, (y1 - y0) / 2
        slope = (ridge - eaves) / max(half, 0.1)
        beyond = overhang if hip else 0.12
        left, right = x0 - beyond, x1 + beyond
        front, back = y0 - overhang, y1 + overhang
        edge = eaves - overhang * slope
        pull = min(hip, (x1 - x0) / 2 - 0.01) + overhang if hip else 0
        start, end = left + pull, right - pull
        self.face([(left, front, edge), (right, front, edge), (end, middle, ridge), (start, middle, ridge)], roof)
        self.face([(right, back, edge), (left, back, edge), (start, middle, ridge), (end, middle, ridge)], roof)
        if hip:
            self.face([(right, front, edge), (right, back, edge), (end, middle, ridge)], roof)
            self.face([(left, back, edge), (left, front, edge), (start, middle, ridge)], roof)
        else:
            triangle = [(0, eaves), (y1 - y0, eaves), (half, ridge)]
            self.gable_end((x1, y0), (x1, y1), triangle, walls)
            self.gable_end((x0, y1), (x0, y0), triangle, walls)
        pitched = ridge - eaves > 0.5
        capping = {"slate": "lead", "clay-tile": "clay-tile"}.get(roof)
        if capping and pitched and right - left > 2.5:
            low, high = ridge - 0.13 * slope + 0.02, ridge + 0.07
            self.face(
                [(start, middle - 0.13, low), (end, middle - 0.13, low), (end, middle, high), (start, middle, high)], capping
            )
            self.face(
                [(start, middle, high), (end, middle, high), (end, middle + 0.13, low), (start, middle + 0.13, low)], capping
            )
            if hip and pull - overhang > 0.5 and not self.plain:
                for x, y, top in ((left, front, start), (left, back, start), (right, front, end), (right, back, end)):
                    self._strip((x, y, edge + 0.03), (top, middle, ridge + 0.06), 0.11, capping)
        if overhang > 0.12 and not self.plain:
            soffit = edge - 0.1
            self.face([(left, y0, soffit), (right, y0, soffit), (right, front, soffit), (left, front, soffit)], "cream-paint")
            self.face([(left, back, soffit), (right, back, soffit), (right, y1, soffit), (left, y1, soffit)], "cream-paint")
            if capping and pitched:
                self._gutter(left, right, front, -1, edge)
                self._gutter(left, right, back, 1, edge)
        board = "cream-paint" if roof != "lead" else walls
        low = edge - 0.16
        self.face([(left, front, low), (right, front, low), (right, front, edge), (left, front, edge)], board)
        self.face([(right, back, low), (left, back, low), (left, back, edge), (right, back, edge)], board)

    def _strip(self, p, q, half, material):
        """A flat strip along the line p-q, facing up."""
        p, q = np.array(p), np.array(q)
        side = np.array([-(q - p)[1], (q - p)[0], 0])
        side *= half / np.linalg.norm(side)
        corners = [p - side, q - side, q + side, p + side]
        up = np.cross(corners[1] - corners[0], corners[3] - corners[0])[2]
        self.face(corners if up > 0 else corners[::-1], material)

    def _gutter(self, left, right, y, side, z):
        outer, inner = y + side * 0.11, y
        low, high = z - 0.10, z + 0.01
        front = [(left, outer, low), (right, outer, low), (right, outer, high), (left, outer, high)]
        self.face(front if side < 0 else front[::-1], "iron")
        near, far = min(outer, inner), max(outer, inner)
        self.face([(left, near, high), (right, near, high), (right, far, high), (left, far, high)], "shadow")

    def shed(self, x0, y0, x1, y1, z0, start, end, walls, roof, windows=None, along="x"):
        """Four walls under one slope, from height `start` to height `end` along x or y."""

        def height(x, y):
            return start + (end - start) * ((x - x0) / (x1 - x0) if along == "x" else (y - y0) / (y1 - y0))

        low, high = min(start, end), max(start, end)
        corners = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
        for a, b in zip(corners, corners[1:] + corners[:1]):
            za, zb = height(*a), height(*b)
            if min(za, zb) > high - 0.01:
                self.wall(a, b, z0, high, walls, windows)
                continue
            self.wall(a, b, z0, low, walls, windows)
            if max(za, zb) > low + 0.05:
                length = np.hypot(b[0] - a[0], b[1] - a[1])
                self.gable_end(a, b, [(0, low), (length, low), (length, zb), (0, za)], walls)
        self.face([(x, y, height(x, y) + 0.05) for x, y in corners], roof)

    # Round things

    def cone(self, x, y, r0, r1, z0, z1, sides, material, turn=0.0, cap=None):
        """A cylinder, cone or cut-off cone. `turn` is in radians."""
        angles = turn + np.arange(sides + 1) * 2 * np.pi / sides
        c, s = np.cos(angles), np.sin(angles)
        for i in range(sides):
            corners = [(x + r0 * c[i], y + r0 * s[i], z0), (x + r0 * c[i + 1], y + r0 * s[i + 1], z0)]
            if r1 < 1e-3:
                corners.append((x + r1 * c[i + 1], y + r1 * s[i + 1], z1))
            else:
                corners += [(x + r1 * c[i + 1], y + r1 * s[i + 1], z1), (x + r1 * c[i], y + r1 * s[i], z1)]
            self.face(corners, material)
        if cap:
            self.face([(x + r1 * c[i], y + r1 * s[i], z1) for i in range(sides)], cap)

    def chimney(self, x, y, z0, z1, half_x=0.45, half_y=0.35, material=None, pots=2):
        w, d, material = half_x, half_y, material or self.stack
        if self.looks.get(material) in RENDERED:  # a painted house usually has bare chimneys
            material = "old-red-brick"
        if self.plain:
            self.box(x - w, y - d, x + w, y + d, z0, z1, material, "shadow")
            for i in range(pots):
                self.cone(x + (i - (pots - 1) / 2) * w * 0.8, y, 0.17, 0.14, z1, z1 + 0.42, 4, "clay-pot")
            return
        self.box(x - w, y - d, x + w, y + d, z0, z1 - 0.22, material)
        self.box(x - w - 0.07, y - d - 0.07, x + w + 0.07, y + d + 0.07, z1 - 0.22, z1 - 0.08, material, "ashlar")
        self.box(x - w, y - d, x + w, y + d, z1 - 0.08, z1, material, "shadow")
        for i in range(pots):
            px = x + (i - (pots - 1) / 2) * (2 * w / max(pots, 1.6)) * 0.8
            self.cone(px, y, 0.14, 0.115, z1 - 0.02, z1 + 0.42, 7, "clay-pot", cap="shadow")
            self.cone(px, y, 0.15, 0.15, z1 + 0.34, z1 + 0.42, 7, "clay-pot")

    # Runs along the ground: each piece is (x0, y0, x1, y1, ground, height)

    def hedge(self, pieces, material="hedge"):
        """A clipped hedge with rounded shoulders."""
        for i, (x0, y0, x1, y1, ground, height) in enumerate(pieces):
            a, b = np.array([x0, y0]), np.array([x1, y1])
            d = (b - a) / np.hypot(*(b - a))
            side = np.array([-d[1], d[0]])
            w, h = 0.45 + 0.12 * height, height
            section = [(-w, -0.4), (-w, h * 0.80), (-w * 0.55, h), (w * 0.55, h), (w, h * 0.80), (w, -0.4)]
            for (o0, h0), (o1, h1) in zip(section, section[1:]):
                low, high = ground + h0, ground + h1
                self.face(
                    [(*(a + side * o0), low), (*(b + side * o0), low), (*(b + side * o1), high), (*(a + side * o1), high)],
                    material,
                )
            before = i and pieces[i - 1][2:4] == [x0, y0]
            after = i + 1 < len(pieces) and pieces[i + 1][:2] == [x1, y1]
            if not before:
                self.face([(*(a + side * o), ground + z) for o, z in section[::-1]], material)
            if not after:
                self.face([(*(b + side * o), ground + z) for o, z in section], material)

    def boundary(self, pieces, thickness, material, coping=None, coping_height=0.09, footing=0.6):
        """A free-standing wall, with a coping of its own height or just a different top."""
        for x0, y0, x1, y1, ground, height in pieces:
            a, b = np.array([x0, y0]), np.array([x1, y1])
            side = np.array([-(b - a)[1], (b - a)[0]]) / np.hypot(*(b - a)) * thickness / 2
            outline = [tuple(a - side), tuple(b - side), tuple(b + side), tuple(a + side)]
            top = ground + height
            if coping and coping_height:
                self.prism(outline, ground - footing, top, material, None)
                self.prism(outline, top, top + coping_height, coping, coping)
            else:
                self.prism(outline, ground - footing, top, material, coping or material)

    def arrays(self):
        """Corner points, texture positions, and the material and feature of each triangle."""
        return (
            np.array(self.points, "f8").reshape(-1, 3, 3),
            np.array(self.uvs, "f8").reshape(-1, 3, 2),
            np.array(self.materials, "u2"),
            np.array(self.features, "u2"),
        )

    def by_feature(self):
        """The numbers of the triangles in each feature, in the order of `ids`."""
        features = np.array(self.features, "u2")
        order = np.argsort(features, kind="stable")
        return np.split(order, np.searchsorted(features[order], np.arange(1, len(self.ids)))) if self.ids else []


def _opening_at(centre, width, sill, head):
    """Outline of a door or window, counter-clockwise seen from outside."""
    left, right = centre - width / 2, centre + width / 2
    return [(left, sill), (right, sill), (right, head), (left, head)]


def curved_uv(p, normals):
    """Texture positions in metres for a piece of a curve, seen along whichever axis it faces most.

    Its neighbours nearly always face the same way, so the pattern runs on from one to the next.
    """
    axis = np.abs(np.sum(normals, 0)).argmax()
    return p[:, [(1, 2), (0, 2), (0, 1)][axis]]


def flat_uv(p):
    """Texture positions in metres on the plane of a face, level with the ground.

    A round tower is many narrow faces, which would all show the same strip of the pattern. So an upright face begins as far
    along as the way round to it from the east, which carries the pattern on from face to face round the middle of a building.
    """
    corners = p.tolist()  # written out, because this runs for every face and np.cross is slow for so few numbers
    n = [0.0, 0.0, 0.0]
    for (ax, ay, az), (bx, by, bz) in zip(corners, corners[1:] + corners[:1]):
        n = [n[0] + (ay * bz - az * by), n[1] + (az * bx - ax * bz), n[2] + (ax * by - ay * bx)]
    n = np.array(n)
    size = np.sqrt(n.dot(n))
    n = n / size if size else np.array([0, 0, 1.0])
    if abs(n[2]) > 0.95:
        return p[:, :2]
    across = np.array([-n[1], n[0], 0])
    across /= np.sqrt(across.dot(across))
    (ax, ay, az), (bx, by, bz) = n.tolist(), across.tolist()
    up = np.array([ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx])
    round_to_it = 0.0
    if abs(az) < 0.2:
        angle = atan2(ay, ax)
        round_to_it = (p @ n).mean() * (angle if angle > 0.01 - pi else angle + 2 * pi)  # due west is one angle, not two
    return np.stack([p @ across + round_to_it, p @ up], -1)


def flat_uvs(p):
    """The same as `flat_uv`, for many triangles at once."""
    after = p[:, [1, 2, 0]]
    n = np.stack([(p[..., i] * after[..., j] - p[..., j] * after[..., i]).sum(1) for i, j in ((1, 2), (2, 0), (0, 1))], -1)
    size = np.sqrt((n * n).sum(1))
    n = np.where(size[:, None] > 0, n / np.where(size > 0, size, 1)[:, None], [0, 0, 1.0])
    level = np.abs(n[:, 2]) > 0.95
    across = np.stack([-n[:, 1], n[:, 0], np.zeros(len(n))], -1)
    across /= np.where(level, 1, np.sqrt((across * across).sum(1)))[:, None]
    up = np.cross(n, across)
    angle = np.arctan2(n[:, 1], n[:, 0])
    angle = np.where(angle > 0.01 - pi, angle, angle + 2 * pi)
    round_to_it = np.where(np.abs(n[:, 2]) < 0.2, (p * n[:, None]).sum(2).mean(1) * angle, 0.0)
    upright = np.stack([(p * across[:, None]).sum(2) + round_to_it[:, None], (p * up[:, None]).sum(2)], -1)
    return np.where(level[:, None, None], p[..., :2], upright)


class _Turned:
    def __init__(self, mesh, degrees):
        self.mesh = mesh
        a = np.radians(degrees)
        self.turn = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1.0]])

    def __enter__(self):
        mesh = self.mesh
        self.before = mesh.turn
        mesh.turn = mesh.turn @ self.turn

    def __exit__(self, *_):
        self.mesh.turn = self.before
