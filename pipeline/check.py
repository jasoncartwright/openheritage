"""Checks every file a contributor can change, and says how to fix what is wrong."""

import json
import re
from collections import Counter
from datetime import date

import numpy as np
from shapely import box as boxes
from shapely import intersects, make_valid, polygons, transform, union_all
from shapely.geometry import Point, Polygon, box, shape
from shapely.validation import explain_validity

from . import scad, schema, survey_shapes, tidy
from .gltf import read_glb, read_scan
from .identifiers import botanical_names
from .inside import matches
from .list_photos import LARGEST, MOST, PHOTOS
from .list_videos import VIDEOS, WIDEST
from .markdown import faults
from .outline import outline
from .place import (
    AERIAL,
    DATA,
    EYE,
    HISTORY,
    ORGANISATIONS,
    OTHER_ID,
    PICTURES,
    PLACE_LIST,
    PLACES,
    ROOT,
    SHARED,
    SLUG,
    SOURCES,
    Library,
    Place,
    features,
    is_viewpoint,
    place_list,
    places,
    read_package,
    rows,
    shared_sources,
    sources_in,
)
from .scene import Scene
from .shapes import Problem
from .upgrade import PLACE_FILES, SHARED_FILES, out_of_date

TAKEN = {
    "credits",
    "history",
    "landscape",
    "model",
    "photo",
    "photos",
    "sources",
    "walk",
}  # openheritage.uk/place/<slug>/ has something else at each of these

MOST_GROUND = 3  # megabytes, for the picture of the ground from above
SCAN_LICENCES = "CC0-1.0", "CC-BY-4.0", "CC-BY-SA-4.0", "OGL-UK-3.0"
MOST_MEGABYTES = {".glb": 15, ".scad": 0.5}  # for one building's shape
MOST_TRIANGLES = 100_000  # for one building
MOST_MOVING = 30_000  # of those, in the parts that move, because the map works out every corner of them again for each frame
MOST_ACROSS = 400  # metres from a building's zero point
TWICE = 0.25  # of the smaller of two buildings, inside the other, from which they are likely to be the same one
OUTSIDE = 2  # metres that part of a garden can be over its edge
MOST_UP = 180  # metres above its ground
NEAREST = 5  # metres from a viewpoint to what it looks at
ACROSS = 1  # the same, in a room

OTHER_FILES = {"README.md", "LESSONS.md", "ground.webp", "photos.csv", "wildlife.csv", "trees.csv"}

OPEN_LICENCES = re.compile(
    r"ODbL-1\.0|OGL-UK-[123]\.0|CC0-1\.0|CC-BY(-SA)?-[1234]\.\d|PDDL-1\.0"
    r"|LicenseRef-(public-domain|Copernicus|per-photo)|facts-only"
)
NOT_ENGLISH = "non-english name"  # the tag of a place with a name in another language
VIDEO = "video"  # the tag of a place with a video
NEED_EVIDENCE = ("start_date", "end_date", "architect")
CLOSED_SOURCES = re.compile(
    r"google|street ?view|bing (maps|aerial)|apple (maps|look)|mapbox|esri|digimap|mastermap|what3words", re.IGNORECASE
)


class Report:
    """Problems stop a pull request. Notes don't."""

    def __init__(self):
        self.problems, self.notes = [], []

    def problem(self, path, what, where=""):
        self._add(self.problems, path, what, where)

    def note(self, path, what, where=""):
        self._add(self.notes, path, what, where)

    def _add(self, found, path, what, where):
        name = path.relative_to(ROOT).as_posix() if path.is_relative_to(ROOT) else path.as_posix()
        line = f"{name}: {where + ': ' if where else ''}{what}"
        if line not in found:
            found.append(line)


def check(slugs=None, shared=True):
    """Check the shared files and these places, or every place. `shared` can leave out the shared files."""
    report = Report()
    slugs = places() if slugs is None else slugs
    if shared:
        check_shared_sources(report)
        check_place_list(report)
        check_history(report)
        check_shared(report)
    if not report.problems:  # a place can't be drawn while a shared file is broken
        for slug in slugs:
            check_place(PLACES / slug, report)
    if not report.problems:
        check_tidy(report, slugs, shared)
    return report


def check_alone(slug):
    """Check one place without the shared files, for side_by_side.py."""
    return check([slug], shared=False)


class NotANumber(Exception):
    """Python writes NaN and Infinity into JSON without a word, and nothing else can read them."""


def _not_a_number(word):
    raise NotANumber(word)


def load(path, name, report):
    """The file's contents if it matches its schema, otherwise None."""
    try:
        value = json.loads(path.read_text(encoding="utf-8"), parse_constant=_not_a_number)
    except NotANumber as error:
        report.problem(path, f"has {error} where a number belongs, so something couldn't be measured")
        return None
    except UnicodeDecodeError:
        report.problem(path, "isn't saved as UTF-8 text")
        return None
    except json.JSONDecodeError as error:
        report.problem(path, f"isn't valid JSON at line {error.lineno}, column {error.colno}: {error.msg}")
        return None
    if old := out_of_date(value, name):
        report.problem(path, old)
        return None
    found = schema.problems(value, name)
    for where, what in found:
        report.problem(path, what, where)
    return None if found else value


# The list of places


def check_place_list(report):
    known = check_organisations(report)
    value = load(PLACE_LIST, "places", report)
    package = load(DATA / "datapackage.json", "datapackage", report)
    if value:
        seen = set()
        for feature in value["features"]:
            if feature["id"] in seen:
                report.problem(PLACE_LIST, "is in the list twice. Each place needs its own id", feature["id"])
            seen.add(feature["id"])
        check_place_links(value["features"], seen, report)
        check_place_names(value["features"], report)
        check_video_tags(value["features"], {row["place"] for row in rows(VIDEOS)}, report)
        for feature in value["features"]:
            for slug in feature["properties"]["organisations"]:
                if known and slug not in known:
                    report.problem(
                        PLACE_LIST, f"{slug!r} isn't in data/organisations.json. {schema.nearest(slug, known)}", feature["id"]
                    )
    if package:
        check_sources(DATA / "datapackage.json", read_package(DATA / "datapackage.json"), report)
        check_list_photos(package, report)
        check_list_videos(package, report)
        check_aerial(package, report)
    if not report.problems:
        check_inside(report)


def check_inside(report):
    """Places that are drawn in the model of another. Which thing there they are has to be clear."""
    for name, found in matches(places()).items():
        if len(found) > 1:
            several = " and ".join(f"{thing} in {slug}" for slug, thing in found)
            report.problem(PLACE_LIST, f"could be {several}. Give its wikidata id only to the one that is the whole of it", name)
        elif not (picture := PICTURES / f"{name}.webp").exists():
            report.problem(picture, f"is missing. Lists and the map show it. Make it with: python3 -m pipeline cover {name}")


def check_list_photos(package, report):
    """The photographs of places that have no model yet, in data/photos.csv."""
    fields = next(r["schema"]["fields"] for r in package["resources"] if r["path"] == PHOTOS.name)
    check_table(PHOTOS, fields, ("place", "id"), report)
    counts = Counter()
    for line, row in enumerate(rows(PHOTOS), 2):
        slug = row["place"]
        counts[slug] += 1
        if slug not in place_list():
            report.problem(PHOTOS, f"{slug!r} isn't in the list of places. {schema.nearest(slug, place_list())}", f"row {line}")
        if max(int(row["width"] or 0), int(row["height"] or 0)) > LARGEST:
            report.problem(PHOTOS, f"is larger than {LARGEST} pixels", f"row {line}")
    for slug, count in counts.items():
        if count > MOST:
            report.problem(PHOTOS, f"{slug} has {count} photographs, and its page has room for {MOST}")


def check_list_videos(package, report):
    """The videos of places, in data/videos.csv."""
    fields = next(r["schema"]["fields"] for r in package["resources"] if r["path"] == VIDEOS.name)
    check_table(VIDEOS, fields, ("place", "id"), report)
    for line, row in enumerate(rows(VIDEOS), 2):
        slug = row["place"]
        if slug not in place_list():
            report.problem(VIDEOS, f"{slug!r} isn't in the list of places. {schema.nearest(slug, place_list())}", f"row {line}")
        if int(row["width"] or 0) > WIDEST:
            report.problem(VIDEOS, f"is wider than {WIDEST} pixels", f"row {line}")
        if int(row["cover"] or 0) > int(row["seconds"] or 0):
            report.problem(VIDEOS, "has its cover after the end", f"row {line}")


def check_aerial(package, report):
    """The photographs from straight above that files.openheritage.uk has, in data/aerial.csv."""
    fields = next(r["schema"]["fields"] for r in package["resources"] if r["path"] == AERIAL.name)
    check_table(AERIAL, fields, ("place",), report)
    for line, row in enumerate(rows(AERIAL), 2):
        slug = row["place"]
        if slug not in place_list():
            report.problem(AERIAL, f"{slug!r} isn't in the list of places. {schema.nearest(slug, place_list())}", f"row {line}")


def check_history(report):
    value = load(HISTORY, "history", report)
    known = places()
    for slug in value["places"] if value else []:
        if slug not in known:
            report.problem(HISTORY, f"{slug!r} has no folder in data/models/places. {schema.nearest(slug, known)}")


def check_place_links(features, ids, report):
    """Places that say they are part of another, and the ids that places used to have."""
    parents = {feature["id"]: feature["properties"].get("part_of") for feature in features}
    was = {}
    for feature in features:
        name = feature["id"]
        above = parents[name]
        if above and above not in ids:
            report.problem(PLACE_LIST, f"is part of {above!r}, which isn't in the list. {schema.nearest(above, ids)}", name)
        climbed = [name]
        while above and above not in climbed:
            climbed.append(above)
            above = parents.get(above)
        if above == name:
            report.problem(
                PLACE_LIST, "is part of itself. Follow part_of upwards from it and you come back to where you began", name
            )
        for old in feature["properties"].get("old_ids", []):
            if old in ids:
                report.problem(PLACE_LIST, f"used to be {old!r}, but a place has that id now, so old links would go astray", name)
            elif was.setdefault(old, name) != name:
                report.problem(PLACE_LIST, f"used to be {old!r}, but so did {was[old]}. Only one of them can have it", name)


def check_place_names(features, report):
    """Places with a name in another language, which the tag has to find."""
    for feature in features:
        facts = feature["properties"]
        if facts.get("other_names") and NOT_ENGLISH not in facts.get("tags", []):
            report.problem(PLACE_LIST, f"has other_names, so it needs the tag {NOT_ENGLISH!r} too", feature["id"])


def check_video_tags(features, filmed, report):
    """Places with a video have a tag for it, and no others do."""
    for feature in features:
        tagged = VIDEO in feature["properties"].get("tags", [])
        if feature["id"] in filmed and not tagged:
            report.problem(PLACE_LIST, f"has a video in data/videos.csv, so it needs the tag {VIDEO!r} too", feature["id"])
        elif tagged and feature["id"] not in filmed:
            report.problem(PLACE_LIST, f"has the tag {VIDEO!r}, but no video in data/videos.csv", feature["id"])


def check_organisations(report):
    """The ids of the bodies that look after places."""
    value = load(ORGANISATIONS, "organisations", report)
    seen, claimed = set(), {}
    for organisation in value["organisations"] if value else []:
        name = organisation["id"]
        if name in seen:
            report.problem(ORGANISATIONS, "is in the list twice", name)
        seen.add(name)
        for entry in organisation.get("identifiers", []):
            number = f"{entry['scheme']} {entry['id']}"
            if claimed.setdefault(number, name) != name:
                report.problem(ORGANISATIONS, f"{number} belongs to {claimed[number]} already", name)
    return seen


def check_shared_sources(report):
    value = load(SOURCES, "sources", report)
    if value:
        check_sources(SOURCES, value, report)
        names = [source["name"] for source in value["sources"]]
        if names != sorted(names):
            report.problem(SOURCES, "keep these in order of name")


def check_sources(path, package, report):
    seen = set()
    for source in package["sources"]:
        if missing := [key for key in ("title", "license") if key not in source]:
            names = shared_sources()
            report.problem(
                path,
                f"needs {' and '.join(map(repr, missing))}, because it isn't in data/sources.json. "
                f"{schema.nearest(source['name'], names)}",
                f"source {source['name']}",
            )
            continue
        if source["name"] in seen:
            report.problem(path, "is in the list twice", f"source {source['name']}")
        seen.add(source["name"])
        check_licence(path, source["license"], f"source {source['name']}", report)
        if closed := CLOSED_SOURCES.search(f"{source['title']} {source.get('path', '')}"):
            report.problem(path, _closed(closed[0]), f"source {source['name']}")


def check_licence(path, licence, where, report):
    if not OPEN_LICENCES.fullmatch(licence):
        report.problem(
            path,
            f"licence {licence!r} can't be used. It must be an open one that allows changes and any use, written as an "
            "SPDX id such as CC-BY-SA-4.0, OGL-UK-3.0 or CC0-1.0",
            where,
        )


def _closed(name):
    return f"mentions {name!r}, which is copyright. Take the facts from an open source instead (see docs/sources.md)"


# Shared plants, materials and parts


def check_shared(report):
    painted = set(re.findall(r"^  ([a-z]+): \[", (ROOT / "site/public/js/paint.js").read_text(encoding="utf-8"), re.MULTILINE))
    for kind, (file, name) in SHARED_FILES.items():
        for folder in sorted((SHARED / kind).iterdir()):
            path = folder / file
            if not path.exists():
                report.problem(folder, f"needs a {file}")
                continue
            check_slug(folder, report)
            value = load(path, name, report)
            if value and kind == "plants":
                check_plant_ids(path, value, report)
            if value and kind == "materials":
                material = value["materials"][0]
                if material["name"] != folder.name:
                    report.problem(path, f"is called {material['name']!r}, but its folder is {folder.name!r}. Make them the same")
                paint = material["extras"].get("paint")
                if paint and paint not in painted:
                    report.problem(path, f"paint {paint!r} isn't in site/public/js/paint.js. Leave it out for a plain colour")
    if not report.problems:
        library = Library()
        for path in sorted((SHARED / "parts").glob("*/part.json")):
            check_part(path.with_name("part.scad"), library, report)


def check_plant_ids(path, plant, report):
    """If a plant stands for several botanical names, each of its ids has to say which one it is for."""
    names, seen = botanical_names(plant), set()
    for entry in plant.get("identifiers", []):
        where, name = f"{entry['scheme']} {entry['id']}", entry.get("name")
        if len(names) == 1 and name:
            report.problem(path, "doesn't need a 'name', because there is only one in 'scientificName'", where)
        elif len(names) > 1 and name not in names:
            report.problem(path, f"needs a 'name' that says which it is for: {', '.join(names)}", where)
        if (entry["scheme"], name) in seen:
            report.problem(path, f"is a second {entry['scheme']} id for the same name", where)
        seen.add((entry["scheme"], name))


def check_part(path, library, report):
    """See that a shared part can be drawn, by the name that a building would use."""
    if not path.exists():
        report.problem(path, "isn't there. It holds the part's shape")
        return
    try:
        scad.draw_part(path.parent.name, library)
    except Problem as problem:
        report.problem(path, str(problem))


def check_slug(folder, report):
    if not SLUG.fullmatch(folder.name):
        report.problem(folder, "folder names use lower-case letters, numbers and single hyphens")


# A place


def check_place(folder, report):
    before = len(report.problems)
    if folder.name not in place_list():
        report.problem(
            folder, "isn't in data/places.geojson. Use the id from that list as the folder name, or add the place first"
        )
        return
    for path in sorted(folder.iterdir()):
        if path.is_file() and path.name not in PLACE_FILES and path.name not in OTHER_FILES:
            report.problem(path, f"isn't a file a place can have. It can have: {', '.join([*PLACE_FILES, *sorted(OTHER_FILES)])}")
        if path.is_dir() and path.name not in ("buildings", "former", "gardens"):
            report.problem(path, "isn't a folder a place can have. It can have buildings/, former/ and gardens/")
    for name in ("place.json", "datapackage.json"):
        if not (folder / name).exists():
            report.problem(folder, f"needs a {name}. Copy the one in clumber-park and change it")
    for name, kind in PLACE_FILES.items():
        if (folder / name).exists():
            load(folder / name, kind, report)
    check_building_files(folder, report)
    check_garden_files(folder, report)
    if len(report.problems) > before:
        return
    place = Place(folder)
    if "websites" not in place.facts["properties"]:
        report.problem(
            PLACE_LIST,
            "needs 'websites', now that it has a model: its page for visitors on the website of whoever runs it",
            place.slug,
        )
    if not (picture := PICTURES / f"{place.slug}.webp").exists():
        report.problem(picture, f"is missing. The front page shows it. Make it with: python3 -m pipeline cover {place.slug}")
    check_sources(folder / "datapackage.json", place.package, report)
    check_tables(place, report)
    check_ids(place, report)
    for building in place.buildings:
        check_building(place, building, report)
    check_guide(place, report)
    check_planting(place, report)
    check_stone(place, report)
    check_ground_photo(place, report)
    check_rocks(place, report)
    check_woods(place, report)


def check_building_files(folder, report):
    named = set()
    for kind, name in (("buildings", "building"), ("former", "former-building")):
        for path in sorted((folder / kind).glob("*")):
            if path.suffix in MOST_MEGABYTES:
                continue
            if path.suffix != ".geojson":
                report.problem(path, "isn't a building file. Building files end in .geojson, and their shapes in .scad or .glb")
                continue
            if OTHER_ID.fullmatch(path.stem) or not SLUG.fullmatch(path.stem):
                report.problem(
                    path,
                    "give it a plain name in lower case with hyphens, such as chapel.geojson or estate-workshops.geojson. "
                    "Ids go inside, in 'osm', 'listing' and 'wikidata'",
                )
            value = load(path, name, report)
            if value and value["id"] != path.stem:
                report.problem(path, f"has the id {value['id']!r}. Make it {path.stem!r}, the same as the file's name")
            if value is None:  # there is enough to put right already
                named |= {path.with_suffix(suffix) for suffix in MOST_MEGABYTES}
            elif "file" in value.get("model", {}):
                named.add(path.parent / value["model"]["file"])
        for path in sorted((folder / kind).glob("*")):
            if path.suffix in MOST_MEGABYTES and path not in named:
                report.problem(
                    path,
                    "isn't used. Some map tools drop 'model' when they save a building file, so see whether it is missing: "
                    f'"model": {{"file": "{path.name}"}}',
                )


def check_garden_files(folder, report):
    for path in sorted((folder / "gardens").glob("*")):
        if path.suffix != ".geojson" or not SLUG.fullmatch(path.stem):
            report.problem(path, "give it a plain name in lower case with hyphens, such as walled-garden.geojson")
            continue
        value = load(path, "garden", report)
        if value and value["id"] != path.stem:
            report.problem(path, f"has the id {value['id']!r}. Make it {path.stem!r}, the same as the file's name")


def _missing(name, known, kind):
    return f"{name!r} isn't in data/models/shared/{kind}. {schema.nearest(name, known)}"


def check_stone(place, report):
    """The stone, the brick and the roof tiles of a place have to be in the shared library."""
    known = place.library.materials
    for kind, ours in survey_shapes.USUAL.items():
        name = place.settings.get("materials", {}).get(kind, ours)
        if name not in known:
            report.problem(place.folder / "place.json", _missing(name, known, "materials"), f"materials.{kind}")


def check_planting(place, report):
    """Every plant that is asked for has to be in the shared library, and every garden has to say how it is known."""
    known = place.library.plants
    for line in place.settings.get("planting", []):
        if line["plant"] not in known:
            report.problem(place.folder / "place.json", _missing(line["plant"], known, "plants"), "planting")
    for path in sorted((place.folder / "gardens").glob("*.geojson")):
        check_garden(place, path, report)


# What a garden has to say how it knows, and which of its fields that is about
GARDEN_EVIDENCE = {"surface": "surface", "layout": "layout", "plants": "plants", "heights": "plants"}


def check_garden(place, path, report):
    """Its evidence and plants. The schema has seen to the rest."""
    garden, things = json.loads(path.read_text(encoding="utf-8")), features(path)
    known, sources = place.library.plants, {source["name"] for source in place.package["sources"]}
    if path.stem not in {thing["id"] for thing in place.guide}:
        report.problem(path, f"needs an entry in guide.geojson with the id {path.stem!r}, for its name and what visitors read")
    for name in sorted({*sources_in(garden)} - sources):
        report.problem(path, f"source {name!r} isn't in this place's datapackage.json. {schema.nearest(name, sources)}")
    if closed := CLOSED_SOURCES.search(json.dumps(garden)):
        report.problem(path, _closed(closed[0]))
    ids = [thing["id"] for thing in things]
    for name in sorted({name for name in ids if ids.count(name) > 1}):
        report.problem(path, f"two features have the id {name!r}. Change one")
    for thing in things:
        tags, where = thing["properties"], f"feature {thing['id']}"
        for name in ("outline", *(name for name, field in GARDEN_EVIDENCE.items() if field in tags)):
            if name not in garden["evidence"] | tags.get("evidence", {}):
                report.problem(path, f"needs to say how {name!r} is known, here or in the evidence for the whole garden", where)
        for line in tags.get("plants", []):
            if line["plant"] not in known:
                report.problem(path, _missing(line["plant"], known, "plants"), where)
            elif "height" not in line and "height" not in known[line["plant"]]:
                report.problem(path, f"needs a 'height' for {line['plant']}, because its plant.json doesn't have one", where)
    check_garden_shapes(place, path, things, report)


def check_rocks(place, report):
    """Each rock has to say how it is known, and be in the part of the place that is drawn finely enough for its stones."""
    path = place.folder / "rocks.geojson"
    if not place.rocks:
        return
    whole, sources = json.loads(path.read_text(encoding="utf-8")), {source["name"] for source in place.package["sources"]}
    for name in sorted({*sources_in(whole)} - sources):
        report.problem(path, f"source {name!r} isn't in this place's datapackage.json. {schema.nearest(name, sources)}")
    if closed := CLOSED_SOURCES.search(json.dumps(whole)):
        report.problem(path, _closed(closed[0]))
    ids = [rock["id"] for rock in place.rocks]
    for name in sorted({name for name in ids if ids.count(name) > 1}):
        report.problem(path, f"two rocks have the id {name!r}. Change one")
    whole_place = box(*place.settings["extent"])
    core = box(*place.settings.get("core", place.settings["extent"]))
    for rock in place.rocks:
        where, tags = f"feature {rock['id']}", rock["properties"]
        columns = tags["kind"] == "columns"
        for name in ("outline", "heights", "rock", *["width"] * columns, *["colour"] * ("colour" in tags)):
            if name not in whole["evidence"] | tags.get("evidence", {}):
                report.problem(path, f"needs to say how {name!r} is known, here or in the evidence for all the rocks", where)
        found = _drawable(path, rock, report)
        if "width" in tags and not columns and tags["rock"] != "basalt":
            report.problem(
                path, f"is a cliff of {tags['rock']}, so take out its 'width'. Only basalt is drawn with columns", where
            )
        if "colour" in tags and columns:
            report.problem(
                path, "is made of columns, which get their colour from the picture of the ground. Take out its 'colour'", where
            )
        if "height" in tags and (columns or "width" not in tags):
            report.problem(path, "has a 'height', which is only for the columns of a cliff with a 'width'", where)
        inside, name = (core, "core") if columns else (whole_place, "extent")
        if found is not None and not inside.contains(transform(found, place.grid.to_grid)):
            report.problem(path, f"is outside the place's {name!r}. Longitude comes before latitude", where)


def check_woods(place, report):
    """Each wood has to say how it is known, name plants that we have, and be in the place."""
    path = place.folder / "woods.geojson"
    if not place.woods:
        return
    whole, sources = json.loads(path.read_text(encoding="utf-8")), {source["name"] for source in place.package["sources"]}
    for name in sorted({*sources_in(whole)} - sources):
        report.problem(path, f"source {name!r} isn't in this place's datapackage.json. {schema.nearest(name, sources)}")
    if closed := CLOSED_SOURCES.search(json.dumps(whole)):
        report.problem(path, _closed(closed[0]))
    ids = [wood["id"] for wood in place.woods]
    for name in sorted({name for name in ids if ids.count(name) > 1}):
        report.problem(path, f"two woods have the id {name!r}. Change one")
    known, extent = place.library.plants, box(*place.settings["extent"])
    for wood in place.woods:
        where, tags = f"feature {wood['id']}", wood["properties"]
        for name in ("outline", "heights", "plants"):
            if name not in whole["evidence"] | tags.get("evidence", {}):
                report.problem(path, f"needs to say how {name!r} is known, here or in the evidence for all the woods", where)
        for line in tags["plants"]:
            if line["plant"] not in known:
                report.problem(path, _missing(line["plant"], known, "plants"), where)
            elif "height" not in line and "height" not in known[line["plant"]]:
                report.problem(path, f"needs a 'height' for {line['plant']}, because its plant.json doesn't have one", where)
        found = _drawable(path, wood, report)
        if found is not None and not extent.contains(transform(found, place.grid.to_grid)):
            report.problem(path, "is outside the place's 'extent'. Longitude comes before latitude", where)


def _drawable(path, thing, report):
    """The shape of a feature, or None if it is one that can't be drawn."""
    where = f"feature {thing['id']}"
    if thing["geometry"]["type"] == "Polygon" and len(thing["geometry"]["coordinates"]) > 1:
        report.problem(path, "has a hole in it. Split it into two shapes that go round the hole", where)
    elif not (found := shape(thing["geometry"])).is_valid:
        report.problem(path, f"crosses or touches itself ({explain_validity(found)})", where)
    else:
        return found


def check_garden_shapes(place, path, things, report):
    """Every shape has to be one that can be drawn, and inside the garden, which has to be inside the place."""
    edges = [thing for thing in things if thing["properties"]["kind"] == "outline"]
    if len(edges) != 1:
        report.problem(path, f"needs one feature of the kind 'outline', for its edge. It has {len(edges)}")
        return
    shapes = {}
    for thing in things:
        if (found := _drawable(path, thing, report)) is not None:
            shapes[thing["id"]] = transform(found, place.grid.to_grid)
    edge = shapes.pop(edges[0]["id"], None)
    if edge is None:
        return
    if not box(*place.settings["extent"]).contains(edge):
        report.problem(path, "is outside the place's 'extent'. Longitude comes before latitude", f"feature {edges[0]['id']}")
        return
    room = edge.buffer(OUTSIDE)
    for name, found in shapes.items():
        if not room.contains(found):
            report.problem(
                path, f"is more than {OUTSIDE} m outside the garden's outline. Longitude comes before latitude", f"feature {name}"
            )


def check_ids(place, report):
    """One file for each building, and one address on openheritage.uk for each thing: no two can claim the same id."""
    guide = {feature.get("id") for feature in place.guide}
    names = guide | {building.id for building in place.buildings}
    walks = [walk["id"] for walk in place.settings.get("walks", [])]
    for name in sorted({name for name in walks if walks.count(name) > 1}):
        report.problem(place.folder / "place.json", f"two walks have the id {name!r}. Change one")
    for name in sorted(names & TAKEN):
        report.problem(place.folder, f"nothing can have the id {name!r}, because the site uses that address for something else")
    claimed = {}
    for building in place.buildings:
        if building.id in guide:
            report.problem(building.path, f"{building.id!r} is the id of something in guide.geojson too. Rename one of them")
        for name in [*building.outlines, building.tags.get("wikidata")]:  # one list entry can cover several buildings
            if name and claimed.setdefault(name, building) is not building:
                report.problem(
                    building.path,
                    f"{name} is in {claimed[name].path.name} already. If they are the same building, keep one file. "
                    "If one entry covers both, leave it in the main one only",
                )
    for feature in place.furniture:
        if (name := feature["properties"]["osm"]) in claimed:
            report.problem(
                place.folder / "furniture.geojson",
                f"{name} is in {claimed[name].path.name} already, so it would be drawn twice. Remove it here",
            )


def check_building(place, building, report):
    path, tags, model = building.path, building.tags, building.model
    check_facts(place, path, building.feature, bool(model), "", report)
    ids = [part["id"] for part in model.get("parts", [])]
    for name in sorted({name for name in ids if ids.count(name) > 1}):
        report.problem(path, f"two parts have the id {name!r}. Change one")
    for part in building.parts.values():
        if closed := CLOSED_SOURCES.search(json.dumps(part)):
            report.problem(path, _closed(closed[0]), f"part {part['id']}")
        check_words(place, path, part, f"part {part['id']}, ", report)
    for tag in ("ref:GB:nhle", "HE_ref"):
        if tag in tags:
            report.problem(path, f'write it as "listing": ["NHLE {tags[tag]}"] instead', tag)
    if building.former:
        standing = {b.id for b in place.buildings if not b.former} | set(place.surveyed)
        for name in tags.get("still_here", []):
            if name not in standing:
                report.problem(path, f"still_here {name!r} isn't a standing building here")
    for name in tags.get("openmap_local", "").split(";"):
        if name and not place.survey_of(name):
            report.problem(path, f"{name} isn't in buildings.geojson. If basic has run again, look for its new id there")
    walls = {f["properties"].get("osm") for f in place.barriers}
    if building.on_top and not any(osm in walls or place.survey_of(osm) for osm in building.outlines):
        report.problem(path, "on_top_of_survey needs an 'osm' id that is in buildings.geojson or barriers.geojson. Remove it")
        return

    if not model:
        return
    if "movements" in model:
        check_movements(building, report)
    if building.scan:
        check_scan(place, building, report)
    if check_shape(place, building, report):
        check_drawing(place, building, report)


def check_movements(building, report):
    """What a button moves has to be there to be seen, and somebody has to know how it moves."""
    path, parts, found = building.path, building.parts, building.model["movements"]
    if building.former:
        report.problem(path, "is no longer there, so nothing in it can move. Remove 'movements'", "model")
        return
    if "movement" not in building.tags["evidence"]:
        report.problem(path, "needs to say how 'movement' is known: what moves, which way and how far", "evidence")
    names = [movement["id"] for movement in found]
    for name in sorted({name for name in names if names.count(name) > 1}):
        report.problem(path, f"two movements have the id {name!r}. Change one")
    for movement in found:
        where = f"movement {movement['id']}"
        if movement["kind"] == "onwards" and "back" in movement:
            report.problem(path, "always goes onwards, so it has no way back. Remove 'back', or make it there-and-back", where)
        for move in movement["moves"]:
            name = move["part"]
            if name not in parts:
                report.problem(path, f"moves {name!r}, which isn't among the parts. {schema.nearest(name, [*parts])}", where)
            elif name not in (building.shown or []):
                report.problem(path, f"moves {name!r}, which the map doesn't show. Only what is outside and still there can move", where)
            if building.moving.count(name) > 1:
                report.problem(path, f"{name!r} is moved twice. Give each part one move, or make two parts of it", where)
            if "turn" in move and not any(move["turn"]["axis"]):
                report.problem(path, f"the axis of {name!r} has no length. Use [0, 1, 0] for one that runs along y", where)


def check_facts(place, path, feature, drawn, where, report):
    """What is said about a building or a thing in the guide: how it is known, its sources, its photos and its words."""
    tags = feature["properties"]
    inside = f"{where}, " if where else ""
    fields = [*tags, *(["movement"] if "movements" in feature.get("model", {}) else [])]
    check_evidence(path, tags, drawn, f"{inside}evidence", report, fields)
    sources = {source["name"] for source in place.package["sources"]}
    for name in dict.fromkeys(sources_in(feature)):
        if name not in sources:
            report.problem(
                path,
                f"source {name!r} isn't in this place's datapackage.json. Add it there, or use: {', '.join(sorted(sources))}",
                where,
            )
    check_photos(place, path, tags, where, report)
    for field in ("how", "description"):
        if closed := CLOSED_SOURCES.search(tags.get(field, "")):
            report.problem(path, _closed(closed[0]), f"{inside}{field}")
    check_words(place, path, tags, inside, report)


def check_words(place, path, tags, inside, report):
    """The words that the map shows as "How we made this model" are Markdown, and each link has to go somewhere."""
    notes = {f"evidence, {what}, note": known["note"] for what, known in tags.get("evidence", {}).items() if "note" in known}
    for field, text in ({key: tags[key] for key in ("how",) if key in tags} | notes).items():
        for fault in faults(place, text):
            report.problem(path, fault, inside + field)


def check_evidence(path, tags, drawn, where, report, fields=None):
    """Everything drawn, and every fact that sources often disagree about, has to say how it is known.

    `fields` are what else there can be evidence for, which is usually any of the tags.
    """
    fields = fields or [*tags]
    evidence = tags["evidence"]
    about = schema.load("common")["$defs"]["evidence"]["properties"]
    needed = [*about] if drawn else ["position"]
    for name in [*needed, *(tag for tag in NEED_EVIDENCE if tag in tags)]:
        if name not in evidence:
            hint = f"{about[name]['description']} " if name in about else ""
            report.problem(path, f'needs to say how {name!r} is known. {hint}If nothing says so, its basis is "guess"', where)
    for name in evidence:
        if name not in about and name not in fields:
            report.problem(path, f"is for {name!r}, which this file doesn't have. {schema.nearest(name, [*about, *fields])}", where)


def check_ground_photo(place, report):
    path, about = place.folder / "ground.webp", place.settings.get("ground_photo")
    if about is None:
        if path.exists():
            report.problem(path, "isn't used. Say where it goes in 'ground_photo' in place.json")
        return
    if not path.exists():
        report.problem(path, "isn't there. 'ground_photo' in place.json says where it goes")
    elif path.stat().st_size > MOST_GROUND * 1e6:
        report.problem(path, f"is {path.stat().st_size / 1e6:.1f} MB. The most is {MOST_GROUND} MB. Make it coarser")
    if about["source"] not in {source["name"] for source in place.package["sources"]}:
        report.problem(place.folder / "place.json", f"source {about['source']!r} isn't in datapackage.json", "ground_photo")
    (west, south, east, north), extent = about["box"], place.settings["extent"]
    if not (extent[0] <= west < east <= extent[2] and extent[1] <= south < north <= extent[3]):
        report.problem(place.folder / "place.json", "its box isn't inside the place's extent", "ground_photo")


def check_scan(place, building, report):
    """A scan is somebody else's work, so it needs a source with a licence that lets us use it, and stays apart from our own."""
    source = next((source for source in place.package["sources"] if source["name"] == building.scan), None)
    if not source:
        report.problem(
            building.path, f"scan {building.scan!r} isn't in this place's datapackage.json. Add it to the sources", "model"
        )
    elif source.get("license") not in SCAN_LICENCES or "credit" not in source:
        report.problem(
            place.folder / "datapackage.json",
            f"source {building.scan!r} is a scan, so it needs a credit and one of these licences: {', '.join(SCAN_LICENCES)}",
        )
    if building.shape.suffix != ".glb":
        report.problem(building.path, "a scan is a .glb file with its picture inside it", "model")
    for field in ("parts", "movements", "on_top_of_survey"):
        if building.model.get(field):
            report.problem(building.path, f"a scan can't have {field!r}", "model")
    if building.former:
        report.problem(building.path, "is no longer there, so nobody can have scanned it", "model")


def check_shape(place, building, report):
    """See that every part of a shape file can be drawn, also those that aren't on the map."""
    path = building.shape
    if not path.exists():
        report.problem(path, "is named in the building file but isn't there")
        return False
    megabytes = path.stat().st_size / 1e6
    most = MOST_MEGABYTES[path.suffix]
    if megabytes > most:
        hint = "Use loops instead of long lists of points" if path.suffix == ".scad" else "Leave out faces nobody can see"
        report.problem(path, f"is {megabytes:.1f} MB. The most is {most} MB. {hint}")
        return False
    try:
        if path.suffix == ".scad":
            if closed := CLOSED_SOURCES.search(path.read_text(encoding="utf-8")):
                report.problem(path, _closed(closed[0]))
            scad.draw(path, place.library, building.parts)
        elif building.scan:
            read_scan(path)
        else:
            read_glb(path, place.library.materials, building.parts)
    except UnicodeDecodeError:
        report.problem(path, "isn't saved as UTF-8 text")
        return False
    except Problem as problem:
        report.problem(path, str(problem))
        return False
    return True


def check_drawing(place, building, report):
    """Draw it, and see that it is a sensible size and in the right place."""
    scene = Scene(place)
    scene.building(building, None if building.shown is None else building.shown or [*building.parts])
    points = scene.mesh.arrays()[0]
    if len(points) == 0:
        report.problem(building.path, "draws nothing")
        return
    if len(points) > MOST_TRIANGLES:
        report.problem(
            building.path, f"takes {len(points):,} triangles. The most is {MOST_TRIANGLES:,}. Use fewer sides, or less detail"
        )
    if (moving := sum(scene.triangles(f"{building.id}/{part}") for part in building.moving)) > MOST_MOVING:
        report.problem(
            building.path, f"moves {moving:,} triangles. The most is {MOST_MOVING:,}. Leave what stays still out of the parts that move"
        )
    x, y = place.grid.to_grid(building.anchor)
    west, south, east, north = place.settings["extent"]
    if not (west <= x <= east and south <= y <= north):
        report.problem(building.path, "is outside this place's area. Check that geometry has longitude first, then latitude")
        return
    zero = np.array([x, y, building.tags["ele"]]) - [*scene.origin, 0]
    away = points.reshape(-1, 3) - zero
    if np.abs(away[:, :2]).max() > MOST_ACROSS:
        report.problem(building.path, f"reaches {np.abs(away[:, :2]).max():.0f} m from its zero point. Lengths are in metres")
    if away[:, 2].max() > MOST_UP:
        report.problem(building.path, f"is {away[:, 2].max():.0f} m high. Lengths are in metres")
    if away[:, 2].min() > 1:
        report.problem(building.path, f"floats {away[:, 2].min():.1f} m above the ground")
    if not (building.former or building.on_top or building.lies_on_ground):
        check_twice(place, building, points[..., :2] + scene.origin, report)


def check_twice(place, building, triangles, report):
    """See that no ordinary building stands inside this one, because the maps have it under an id that this file lacks."""
    across, along = triangles[:, 1] - triangles[:, 0], triangles[:, 2] - triangles[:, 0]
    triangles = triangles[np.abs(across[:, 0] * along[:, 1] - across[:, 1] * along[:, 0]) > 1e-6]  # walls are only lines here
    if not len(triangles):
        return
    low, high = triangles.min(axis=1), triangles.max(axis=1)
    bounds = boxes(*low.T, *high.T)
    whole_box = box(*low.min(axis=0), *high.max(axis=0))
    for name, plan in place.plans.items():
        if not plan.intersects(whole_box):
            continue
        above = triangles[intersects(bounds, plan)]
        shared = union_all(polygons(above), grid_size=0.01).intersection(make_valid(plan)).area if len(above) else 0
        if shared < 1:
            continue
        if shared / plan.area < TWICE:  # it can still be most of this one
            whole = transform(shape(outline(place, building)), place.grid.to_grid).area
            if not whole or shared / whole < TWICE:
                continue
        kind = "openmap_local" if name.startswith("os-") else "osm"
        report.note(
            building.path,
            f"{name} in buildings.geojson is drawn too, and {shared:.0f} m² of it stand inside this one. "
            f"If this one stands in its place, add it to {kind!r} here. If not, see that the two only touch",
        )


def check_photos(place, path, tags, where, report):
    for photo in tags.get("photos", []):
        if photo not in place.photos:
            report.problem(path, f"photo {photo} isn't in this place's photos.csv", where)


def check_guide(place, report):
    path = place.folder / "guide.geojson"
    ids = {b.id for b in place.buildings if "group" in b.tags}
    for feature in place.guide:
        if "id" not in feature:
            report.problem(path, f"{feature['properties']['name']!r} needs an id")
            return
        ids.add(feature["id"])
        check_facts(place, path, feature, False, f"feature {feature['id']}", report)
        if is_viewpoint(feature["properties"]):
            check_viewpoint(place, path, feature, report)
    if "guide" not in place.settings:
        return
    path = place.folder / "place.json"
    for name in sorted(ids - set(place.settings["guide"])):
        report.problem(path, f"guide is missing {name!r}. Add it where it should be listed")
    for name in place.settings["guide"]:
        if name not in ids:
            report.problem(path, f"{name!r} isn't in the guide or among the buildings with a 'group'. Remove it or fix the id")


def check_viewpoint(place, path, feature, report):
    """Somebody has to be able to stand there, with something to look at."""
    where, view = f"feature {feature['id']}", feature["properties"]["view"]
    if view["from"] != feature["geometry"]["coordinates"][:2]:
        report.problem(path, "stands at one point in 'geometry' and at another in 'from' of its 'view'. Make them the same", where)
        return
    stands, looks = (np.array(place.grid.to_grid(view[end])) for end in ("from", "to"))
    nearest = ACROSS if "inside" in view else NEAREST
    if np.hypot(*(looks - stands)) < nearest:
        report.problem(path, f"looks at something less than {nearest} m away. Its 'to' only has to be in the right direction", where)
    if not box(*place.settings["extent"]).contains(Point(stands)):
        report.problem(path, "stands outside the place's 'extent'. Longitude comes before latitude", where)
        return
    if "inside" in view:
        building = next((b for b in place.buildings if b.id == view["inside"]), None)
        if not building or not building.rooms or "group" not in building.tags:
            fault = f"is inside {view['inside']!r}, which isn't a building in the guide with a part that is inside or underground"
            report.problem(path, fault, where)
        elif not transform(shape(outline(place, building)), place.grid.to_grid).buffer(ACROSS).contains(Point(stands)):
            report.problem(path, f"stands outside {building.id}, and its 'view' says that it is inside", where)
        return
    for name in _over(place, Point(stands), view.get("height", EYE)):
        report.problem(path, f"stands inside {name}, or under it. Move it, or give a 'height' that is above it", where)


def _over(place, spot, height):
    """The buildings that have something above a camera so many metres from the ground."""
    for name, plan in place.plans.items():
        if plan.contains(spot):
            blocks = [f["properties"] for f in place.surveyed[name] if "height" in f["properties"]]
            if any(tags["height"] > height for tags in blocks):
                yield name
    for building in place.buildings:
        if building.former or not building.model:
            continue
        if not transform(shape(outline(place, building)), place.grid.to_grid).contains(spot):
            continue
        scene = Scene(place)
        scene.building(building)
        triangles = scene.mesh.arrays()[0]
        above = triangles[..., 2].max(axis=1) > building.tags["ele"] + height
        middle = np.array([spot.x, spot.y]) - scene.origin
        over = [Polygon(flat).contains(Point(middle)) for flat in triangles[above][..., :2]]
        if any(over):
            yield building.id


def check_tables(place, report):
    """CSV files against the columns described in datapackage.json."""
    described = {r.get("path"): r.get("schema", {}).get("fields", []) for r in place.package["resources"]}
    for path in sorted(place.folder.glob("*.csv")):
        fields = described.get(path.name)
        if not fields:
            report.problem(path, "isn't described in this place's datapackage.json. Copy the description from clumber-park")
            continue
        check_table(path, fields, (fields[0]["name"],), report)
        check_sizes(path, report)


def check_sizes(path, report):
    """Publishing stops at a photograph whose size in a table is larger than the copy that it makes."""
    for line, row in enumerate(rows(path), 2):
        sides = [int(side) for side in (row.get("width"), row.get("height")) if side and side.isdigit()]
        if max(sides, default=0) > LARGEST:
            what = f"{row['width']} by {row['height']} is too large. Give the size of a copy {LARGEST} pixels at most"
            report.problem(path, what, f"row {line}")


def check_table(path, fields, key, report):
    """One CSV file against its columns. `key` names those that no two rows have the same."""
    table = rows(path)
    names = [field["name"] for field in fields]
    if table and list(table[0]) != names:
        report.problem(path, f"columns should be: {', '.join(names)}")
        return
    seen = set()
    for line, row in enumerate(table, 2):
        for field in fields:
            if problem := _cell(row[field["name"]], field):
                report.problem(path, f"{field['name']} {problem}", f"row {line}")
        same = tuple(row[name] for name in key)
        if same in seen:
            report.problem(path, f"{' and '.join(key)} {', '.join(same)} is there twice", f"row {line}")
        seen.add(same)
        check_licence(path, row["license"], f"row {line}", report)


def _cell(value, field):
    if not value:
        return "is empty" if field.get("constraints", {}).get("required") else ""
    try:
        {"integer": int, "number": float}.get(field["type"], str)(value)
    except ValueError:
        return f"should be a {'whole number' if field['type'] == 'integer' else 'number'}, not {value!r}"
    if field["name"] == "year" and not 1500 <= int(value) <= date.today().year:
        return f"{value} can't be right"
    return ""


def check_tidy(report, slugs, shared):
    files = tidy.wanted_shared() if shared else {}
    for slug in slugs:
        files |= tidy.wanted_in(slug)
    for path, text in files.items():
        if not path.exists() or path.read_text(encoding="utf-8") != text:
            report.problem(path, "isn't tidy. Run: python3 -m pipeline tidy")
