"""Reads a place's folder and the shared library."""

import csv
import json
import re
from dataclasses import dataclass, field
from functools import cache, cached_property
from pathlib import Path

import numpy as np
from shapely import transform, union_all
from shapely.geometry import shape

from .dates import in_words
from .geo import GRIDS

ROOT = Path(__file__).resolve().parent.parent
PICTURES = ROOT / "site" / "public" / "img" / "places"  # what the front page shows
DATA = ROOT / "data"
MODELS = DATA / "models"
PLACES = MODELS / "places"
SHARED = MODELS / "shared"
PLACE_LIST = DATA / "places.geojson"
ORGANISATIONS = DATA / "organisations.json"
AERIAL = DATA / "aerial.csv"
SOURCES = DATA / "sources.json"
HISTORY = DATA / "history.json"

VIEWPOINTS = "Viewpoints"  # the group in the guide of spots to look from
EYE = 1.6  # metres from the ground to somebody's eyes
SLUG = re.compile(r"[a-z0-9]+(-[a-z0-9]+)*")
OTHER_ID = re.compile(r"[nwr]\d+|q\d+|(nhle|lb|sm|cadw)-?\d+")  # what people might name a file after instead


def read(path):
    with open(path, encoding="utf-8") as file:
        return json.load(file)


def rows(path):
    with open(path, encoding="utf-8", newline="") as file:
        return list(csv.DictReader(file))


@cache
def place_list():
    """Every place in data/places.geojson, by slug."""
    return {feature["id"]: feature for feature in read(PLACE_LIST)["features"]}


@cache
def organisations():
    """Every body that looks after places, by slug."""
    return {organisation["id"]: organisation for organisation in read(ORGANISATIONS)["organisations"]}


def guesses(known):
    """What is only a guess, in words, from the `evidence` of a building, a part of one or a thing in the guide."""
    return [
        (evidence.get("note") or what.replace("_", " ").capitalize()).rstrip(".")
        for what, evidence in known.get("evidence", {}).items()
        if evidence["basis"] == "guess"
    ]


def sources_in(value):
    """Every source named anywhere in a file, however deep."""
    if isinstance(value, dict):
        yield from value.get("sources", [])
        for inner in value.values():
            yield from sources_in(inner)
    elif isinstance(value, list):
        for inner in value:
            yield from sources_in(inner)


@cache
def shared_sources():
    """The sources that many places use, by name."""
    return {source["name"]: source for source in read(SOURCES)["sources"]}


def history_corrections(slug):
    """What to say instead, or leave out, in the history of a place, by the id of the entry."""
    return read(HISTORY)["places"].get(slug, {})


def full_source(source):
    """A source from a datapackage.json, with whatever it leaves out filled in from data/sources.json."""
    whole = {**shared_sources().get(source["name"], {}), **source}
    if "credit" in whole and "credit" not in source:
        year, month = source["accessed"][:4], in_words(source["accessed"][:7])
        whole["credit"] = whole["credit"].format(year=year, month=month)
    return whole


def read_package(path):
    """A datapackage.json, with its sources in full."""
    package = read(path)
    return {**package, "sources": [full_source(source) for source in package["sources"]]}


def features(path):
    """The features in a GeoJSON file, or none if the place doesn't have that file."""
    return read(path)["features"] if path.exists() else []


def outline_id(tags):
    """The id of the outline that a measured building came from, on OpenStreetMap or on Ordnance Survey's open map."""
    return tags.get("osm") or tags["openmap_local"]


class Library:
    """Everything in data/models/shared, by folder name."""

    def __init__(self, folder=SHARED):
        self.folder = folder

    def _each(self, kind, file):
        return {path.parent.name: read(path) for path in sorted((self.folder / kind).glob(f"*/{file}"))}

    @cached_property
    def materials(self):
        return {name: file["materials"][0] for name, file in self._each("materials", "material.gltf").items()}

    @cached_property
    def plants(self):
        return self._each("plants", "plant.json")


@dataclass
class Building:
    """One file in buildings/ or former/."""

    path: Path
    feature: dict
    former: bool

    @property
    def slug(self):
        return self.path.stem

    @property
    def tags(self):
        return self.feature["properties"]

    @property
    def ids(self):
        """Every id it has elsewhere, by kind."""
        return {kind: self.tags[kind] for kind in ("osm", "listing", "wikidata") if kind in self.tags}

    @property
    def model(self):
        """How its shape is drawn, or an empty dictionary if it has none."""
        return self.feature.get("model", {})

    @property
    def shape(self):
        """The file that holds its shape, if that is a file of its own."""
        return self.path.parent / self.model["file"] if "file" in self.model else None

    @property
    def scan(self):
        """The source of its shape and the photograph wrapped round it, if somebody else scanned it."""
        return self.model.get("scan")

    @property
    def parts(self):
        """What is known about each named part, by id."""
        return {part["id"]: part for part in self.model.get("parts", [])}

    @property
    def moving(self):
        """The parts that a button on the map moves. Each is drawn by itself, so that nothing is missing where it was."""
        return [move["part"] for movement in self.model.get("movements", []) for move in movement["moves"]]

    @property
    def shown(self):
        """The parts to draw: those outside, and for a standing building only those still there. None means everything."""
        if not self.parts:
            return None
        here = [p for p in self.parts.values() if p.get("where", "outside") == "outside"]
        return [p["id"] for p in here if self.former or "end_date" not in p]

    @property
    def rooms(self):
        """The parts that are inside or underground. The map shows them when a visitor asks to see inside."""
        if self.former:
            return []
        return [p["id"] for p in self.parts.values() if p.get("where", "outside") != "outside" and "end_date" not in p]

    @property
    def anchor(self):
        """Longitude and latitude of the model's own zero point, or of the first corner of its outline."""
        at = self.feature["geometry"]["coordinates"]
        while isinstance(at[0], list):
            at = at[0]
        return at

    @property
    def guessed(self):
        """What a reader shouldn't rely on, in words."""
        parts = [f"{part['name']}: {thing}" for part in self.parts.values() for thing in guesses(part)]
        return guesses(self.tags) + parts

    @property
    def sources(self):
        """Every source that something in the file came from."""
        return list(dict.fromkeys(sources_in(self.feature)))

    @property
    def id(self):
        """The name the map and the guide know this building by."""
        return f"former-{self.slug}" if self.former else self.slug

    @property
    def osm(self):
        """The OpenStreetMap ids of everything this file draws. Most have one, and some have none."""
        return [osm for each in (self.tags, *self.parts.values()) if "osm" in each for osm in each["osm"].split(";")]

    @property
    def outlines(self):
        """The ids of every outline it covers, on OpenStreetMap or on Ordnance Survey's open map."""
        return self.osm + [name for name in self.tags.get("openmap_local", "").split(";") if name]

    @property
    def on_top(self):
        """Whether this adds to the surveyed shape instead of replacing it."""
        return self.model.get("on_top_of_survey", False)

    @property
    def holds_ground(self):
        """Whether higher ground stands against it, which the map has to keep out of its lower side."""
        return self.model.get("holds_ground", False)

    @property
    def lies_on_ground(self):
        """Whether it is paving, which the ground must not come through."""
        return self.model.get("lies_on_ground", False)


@dataclass
class Place:
    folder: Path
    library: Library = field(default_factory=Library)

    @property
    def slug(self):
        return self.folder.name

    @property
    def facts(self):
        return place_list()[self.slug]

    @cached_property
    def package(self):
        return read_package(self.folder / "datapackage.json")

    @cached_property
    def settings(self):
        """What the build needs to know about the place. General facts are in data/places.geojson."""
        return read(self.folder / "place.json")

    @property
    def grid(self):
        """The national grid it is built on."""
        return GRIDS[self.settings["crs"]]

    @property
    def ground_photo(self):
        """A sharp picture of the ground from straight above, if it has one. place.json says where it goes."""
        return self.folder / "ground.webp" if "ground_photo" in self.settings else None

    @cached_property
    def buildings(self):
        """Buildings with a file of their own, standing ones first."""
        return [
            Building(path, read(path), folder == "former")
            for folder in ("buildings", "former")
            for path in sorted((self.folder / folder).glob("*.geojson"))
        ]

    @cached_property
    def replaced(self):
        """Ids of the outlines whose surveyed shape gives way to a building's own."""
        return {osm for b in self.buildings if b.model and not b.former and not b.on_top for osm in b.outlines}

    @cached_property
    def outlines(self):
        """What outline.py has worked out so far, by building."""
        return {}

    @cached_property
    def measured(self):
        """Every building the laser survey measured, by the id of its outline. A part with an id of its own is one too."""
        found = {}
        for feature in features(self.folder / "buildings.geojson"):
            found.setdefault(outline_id(feature["properties"]), []).append(feature)
        return found

    @cached_property
    def surveyed(self):
        """The measured buildings that are drawn as they were measured."""
        whole = lambda parts: parts[0]["properties"].get("part_of")
        return {osm: parts for osm, parts in self.measured.items() if self.replaced.isdisjoint((osm, whole(parts)))}

    @cached_property
    def plans(self):
        """The ground under each of those, on the grid."""
        found = {}
        for name, parts in self.surveyed.items():
            blocks = [shape(f["geometry"]) for f in parts if f["geometry"]["type"] == "Polygon"]
            if blocks:
                found[name] = transform(union_all(blocks), self.grid.to_grid)
        return found

    @cached_property
    def walls(self):
        """How many square metres of wall the measured buildings have, which is what their windows go by."""
        area = 0
        for parts in self.surveyed.values():
            for part in parts:
                tags, plan = part["properties"], part["geometry"]
                if tags["building:part"] == "yes":
                    for rings in [plan["coordinates"]] if plan["type"] == "Polygon" else plan["coordinates"]:
                        around = self.grid.to_grid([corner[:2] for corner in rings[0]])
                        area += np.hypot(*np.diff(around, axis=0).T).sum() * (tags["height"] - tags.get("roof:height", 0))
        return area

    def survey_of(self, osm):
        """What the survey measured of a building, with any of its parts that have ids of their own."""
        return [
            f
            for found in self.measured.values()
            for f in found
            if osm in (outline_id(f["properties"]), f["properties"].get("part_of"))
        ]

    @cached_property
    def barriers(self):
        return features(self.folder / "barriers.geojson")

    @cached_property
    def furniture(self):
        return features(self.folder / "furniture.geojson")

    @cached_property
    def rocks(self):
        return features(self.folder / "rocks.geojson")

    @cached_property
    def woods(self):
        return features(self.folder / "woods.geojson")

    @cached_property
    def photos(self):
        """Photos by id."""
        path = self.folder / "photos.csv"
        return {row["id"]: row for row in rows(path)} if path.exists() else {}

    @cached_property
    def trees(self):
        """Trees that somebody has listed one by one, with their species."""
        path = self.folder / "trees.csv"
        return rows(path) if path.exists() else []

    @cached_property
    def wildlife(self):
        path = self.folder / "wildlife.csv"
        return rows(path) if path.exists() else []

    @cached_property
    def guide(self):
        return features(self.folder / "guide.geojson")


def is_viewpoint(tags):
    """Whether something in the guide is a spot to look from, and not a thing to look at."""
    return tags.get("group") == VIEWPOINTS


def viewpoint(view):
    """A viewpoint's `view`, with its height even if that is the usual one."""
    return {"from": view["from"], "height": view.get("height", EYE), **{end: view[end] for end in ("to", "to_height", "inside") if end in view}}


def places():
    return sorted(path.name for path in PLACES.iterdir() if path.is_dir()) if PLACES.exists() else []
