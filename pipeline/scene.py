"""Draws a whole place, or one building of it, as a single mesh."""

import numpy as np

from . import houses, movements, scad, shapes, survey_shapes
from .geo import compass
from .gltf import read_glb, read_scan
from .markdown import as_html
from .mesh import Mesh

# With more square metres of measured walls than this, buildings outside the core are drawn plainly, or phones couldn't load them.
# It is about 500 houses, or a few dozen office blocks.
TOWN = 100_000
INSIDE = "inside-"  # what the rooms of a building are called, before its id


class Scene:
    def __init__(self, place):
        self.place = place
        self.materials = list(place.library.materials)
        usual = place.settings.get("materials", {})
        self.stone, self.brick, self.tiles = (usual.get(*each) for each in survey_shapes.USUAL.items())
        self.usual = {"stone": self.stone, "brick": self.brick, "clay-tile": self.tiles}
        self.origin, self.grid = place.settings["origin"], place.grid
        self.mesh = Mesh(self.origin, self.materials)
        self.mesh.stack = "brick" if self.stone == "stone" or usual.get("walls") == "brick" else self.stone
        self.info = {}  # how each model was made, shown on the map
        self.town = place.walls > TOWN
        self.names = {
            osm: b.id for b in place.buildings if b.on_top or not b.model for osm in b.outlines
        }  # surveyed shapes with a file

    def everything(self):
        for osm in self.place.surveyed:
            self.surveyed(osm)
        for building in self.place.buildings:
            if building.model:
                self.building(building)
            elif building.id in self.info:  # it was measured, and has a file of facts
                self.info[building.id] |= {"name": building.tags["name"], **building.ids}
        self.barriers()
        self.furniture()
        return self

    def surveyed(self, osm):
        features = self.place.surveyed[osm]
        x, y, turn, parts = survey_shapes.building(features, self.grid)
        name = self.names.get(osm, osm)
        self.mesh.feature(name)
        self.mesh.frame(x, y, 0, turn)
        like = houses.look(osm, x, y, self.usual, survey_shapes.largest(parts))
        self.mesh.door = like.door if any(f["properties"].get("door") == "yes" for f in features) else None
        self.mesh.windows = like.windows
        west, south, east, north = self.place.settings["core"]
        self.mesh.plain = self.town and not (west <= x <= east and south <= y <= north)
        self.mesh.looks = like.materials
        shapes.draw_joined(self.mesh, parts)
        self.mesh.door, self.mesh.windows, self.mesh.plain = None, houses.SASH, False
        self.mesh.looks = {}
        blocks = [f["properties"] for f in features if f["properties"]["building:part"] == "yes"]
        self.info[name] = {
            "how": "laser",
            "parts": [
                {
                    "eave": round(t["height"] - t.get("roof:height", 0), 1),
                    "ridge": round(t["height"], 1),
                    "assumed": t.get("source:height") == "assumed",
                }
                for t in blocks
            ],
        }

    def building(self, building, parts=None):
        """Draw a building from its own files: the named parts, or those a visitor would see, with its rooms apart."""
        every = [*building.parts]
        wanted = building.shown if parts is None else [p for p in parts if p not in building.rooms]
        moving = [p for p in building.moving if p in (wanted or [])]
        still = [p for p in wanted if p not in moving] if moving else wanted
        self._draw(building, f"{building.id}/details" if building.on_top else building.id, still)
        for part in moving:
            self._draw(building, f"{building.id}/{part}", [part])
        self._movements(building, moving)
        if rooms := [p for p in every if p in building.rooms and (parts is None or p in parts)]:
            self._draw(building, INSIDE + building.id, rooms, turned_out=True)
            self.info[INSIDE + building.id] = {"name": f"{building.tags['name']}, inside"}
        self.info[building.id] = {**self.info.get(building.id, {}), "how": "hand", "name": building.tags["name"]}
        self.info[building.id] |= {"note": as_html(self.place, building.tags["how"]), **building.ids}

    def _draw(self, building, name, wanted, turned_out=False):
        """A room is drawn as the space in it. Turned inside out, its walls face whoever is in it."""
        mesh, model = self.mesh, building.model
        mesh.feature(name)
        mesh.frame(*self.grid.to_grid(building.anchor), building.tags["ele"], model.get("turn", 0))
        if building.scan:
            mesh.scan(*read_scan(building.shape))
            return
        if building.shape and building.shape.suffix == ".scad":
            clocks = not turned_out and "/" not in name.removesuffix("/details")  # the hands of one that moves stay as they are
            drawn = scad.draw(building.shape, self.place.library, building.parts, wanted, clocks)
            points, uvs = drawn.points, drawn.uvs(self.place.library)
            if turned_out:
                points, uvs = points[:, ::-1], [None if uv is None else uv[::-1] for uv in uvs]
            mesh.triangles(points, drawn.materials, uvs)
            for number, clock in enumerate(drawn.clocks, 1):
                self._clock(building.id, number, clock)
            return
        for points, material, uv, *curve in read_glb(building.shape, self.place.library.materials, building.parts, wanted):
            # only a hand-made model can be a curve
            normals = curve[0] if curve else None
            if turned_out:
                points, uv = points[::-1], None if uv is None else uv[::-1]
                normals = None if normals is None else -normals[::-1]
            mesh.face(points, material, uv, normals)

    def _movements(self, building, drawn):
        """Each part that moves is a feature of its own, which belongs to the building."""
        for movement in building.model.get("movements", []):
            if all(move["part"] in drawn for move in movement["moves"]):
                called = lambda part: f"{building.id}/{part}"
                self.mesh.movements.append(movements.onto(self.mesh, movement, building.id, called))

    def _clock(self, name, number, clock):
        """Each hand of a clock is a feature of its own, which belongs to the building."""
        mesh, hands = self.mesh, {hand: f"{name}/{hand}-hand-{number}" for hand in clock.hands}
        for hand, shapes in clock.hands.items():
            mesh.feature(hands[hand])
            for face in shapes.faces(self.place.library):
                mesh.face(*face)
        hour, minute = clock.time
        mesh.clocks.append(
            {
                **hands,
                "shows": f"{hour:02.0f}:{minute:02.0f}",
                "at": (mesh.turn @ clock.middle + mesh.offset).round(3).tolist(),
                "three": (mesh.turn @ clock.across)[:2].round(5).tolist(),
            }
        )

    def barriers(self):
        """Runs that share an OpenStreetMap id, or a name, become one feature.

        A wall or hedge gives way to a building with its id. A weir stays, because it is the bed under what is drawn on it.
        """
        runs = {}
        for feature in self.place.barriers:
            tags = feature["properties"]
            if "barrier" in tags and tags.get("osm") in self.place.replaced:
                continue
            name = tags.get("osm") or tags["name"].lower().replace(" ", "-")
            runs.setdefault(name, []).append(feature)
        for name, found in runs.items():
            self.mesh.feature(name)
            if called := found[0]["properties"].get("name"):
                self.info[name] = {"name": called}
            self.mesh.frame(*self.origin, 0, 0)
            dressed = survey_shapes.BARRIERS["stone"]
            self.mesh.looks = {"brick": self.brick, dressed: dressed if self.stone == "stone" else self.stone}
            for feature in found:
                shapes.draw(self.mesh, survey_shapes.barrier(feature, self.origin, self.grid))
        self.mesh.looks = {}

    def furniture(self, near=None, within=0):
        """Benches, gates and signs: all of them, or those within so many metres of a point on the grid."""
        library, drawn = self.place.library, {}
        for feature in self.place.furniture:
            where = self.grid.to_grid(feature["geometry"]["coordinates"])
            if near is not None and np.hypot(*(np.array(where) - near)) >= within:
                continue
            tags = feature["properties"]
            self.mesh.feature(tags["osm"])
            front = compass(tags["direction"])  # a part's front faces -y
            self.mesh.frame(*where, tags["ele"], front + 90)
            part = survey_shapes.furniture_part(tags)
            if part not in drawn:
                drawn[part] = scad.draw_part(part, library).faces(library)
            for face in drawn[part]:
                self.mesh.face(*face)

    def triangles(self, name):
        """How many triangles one feature takes."""
        _, _, _, features = self.mesh.arrays()
        return int(np.isin(features, [i for i, k in enumerate(self.mesh.ids) if k == name]).sum())
