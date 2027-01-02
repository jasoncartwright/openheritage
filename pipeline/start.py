"""Starts a new place or a new building file, with everything that can be filled in already."""

import json
import re
from datetime import date

import numpy as np
from shapely.geometry import Polygon

from . import osm, survey_shapes
from .geo import grid_of
from .place import OTHER_ID, PLACES, SLUG, place_list
from .shapes import Problem
from .tidy import as_text
from .upgrade import newest

KEPT_TAGS = ("building", "historic", "architect", "start_date", "amenity", "man_made", "barrier")
WALLS = {
    "brick": "brick",
    "stone": "stone",
    "sandstone": "red-sandstone",
    "limestone": "stone",
    "granite": "granite",
    "render": "render",
    "wood": "timber",
}
LASER = (  # in data/sources.json
    "environment-agency-lidar",
    "belfast-survey",
    "lough-neagh-survey",
    "northern-ireland-coastal-survey",
    "northern-ireland-historic-environment-surveys",
    "northern-ireland-river-surveys",
    "scottish-lidar",
    "welsh-lidar",
)
STOREY, FOOTING = 3.0, 0.5  # metres
SKIN = 0.1  # metres of roof on a flat-topped block
ACROSS = 800  # metres from one side of a new place's area to the other
LEAST_CORE = 400  # metres across the part drawn in most detail

OPENSTREETMAP = {
    "name": "openstreetmap",
    "used_for": "Outlines and names of buildings",
}


def start_place(slug, across=None):
    """The two files every place needs. `across` is how wide its area is, in metres."""
    if slug not in place_list():
        raise Problem(f"{slug} isn't in data/places.geojson. Use the id from that list, or add the place there first")
    folder = PLACES / slug
    if folder.exists():
        raise Problem(f"{folder} is there already")
    facts = place_list()[slug]
    country = facts["properties"]["country"]
    grid = grid_of(country)
    if not grid:
        raise Problem(f"The build has no grid for {country} yet. The ones it knows are in pipeline/geo.py")
    x, y = (int(round(v, -2)) for v in grid.to_grid(facts["geometry"]["coordinates"]))
    settings = {
        "format": newest("place"),
        "crs": grid.crs,
        "origin": [x, y],
        "extent": _square(x, y, across or ACROSS),
    }
    if across:
        settings["core"] = _square(x, y, min(across, max(LEAST_CORE, across / 2)))
    if country == "Scotland":  # the rest of Great Britain has laser surveys nearly everywhere
        settings["contours"] = True
    package = {
        "$schema": "https://datapackage.org/profiles/2.0/datapackage.json",
        "format": newest("datapackage"),
        "name": slug,
        "title": facts["properties"]["name"],
        "licenses": [
            {"name": "ODbL-1.0", "title": "Open Database License 1.0", "path": "https://opendatacommons.org/licenses/odbl/1-0/"}
        ],
        "sources": [OPENSTREETMAP | {"accessed": date.today().isoformat()}],
        "resources": [
            {"name": "readme", "path": "README.md", "title": "What is here", "format": "md", "mediatype": "text/markdown"}
        ],
    }
    folder.mkdir(parents=True)
    _write(folder / "place.json", settings)
    _write(folder / "datapackage.json", package)
    return folder


def _square(x, y, across):
    half = max(1, round(across / 200)) * 100  # to whole hundreds of metres
    return [x - half, y - half, x + half, y + half]


def start_building(place, name, osm_id=None, at=None, ground=None):
    """A building file and a shape file that already draw something: the measured shape if there is one, or a plain block.

    `at` is the latitude and longitude of a building that isn't on OpenStreetMap.
    """
    if not place.folder.exists():
        raise Problem(f"There is no {place.slug} folder yet. Start the place first: python3 -m pipeline start {place.slug}")
    if OTHER_ID.fullmatch(name) or not SLUG.fullmatch(name):
        raise Problem(f"{name!r} can't be a file's name. Use plain words in lower case with hyphens, such as estate-workshops")
    if (osm_id is None) == (at is None):
        raise Problem("Say which building it is, with --osm w135475998, or with --at and its latitude and longitude")
    path = place.folder / "buildings" / f"{name}.geojson"
    if path.exists():
        raise Problem(f"{path} is there already")
    tags, elements = {}, []
    unmapped = osm_id and osm_id.startswith("os-")
    if osm_id:
        tags, elements = _from_openstreetmap(place, osm_id)
    if surveyed := osm_id and osm_id not in place.replaced and place.survey_of(osm_id):
        zero, ground, model = _from_survey(surveyed, place.grid)
        how, laser = ("Shape and heights from the laser survey.", _known("measured", _survey_of(place)))
        evidence = {"position": laser, "outline": laser, "heights": laser, "details": {"basis": "guess"}}
    else:
        if unmapped:
            raise Problem(f"{osm_id} isn't in buildings.geojson")
        if ground is None:
            raise Problem(
                "There is no measured shape for it, so say how high its ground is: --ele 36.5, in metres above sea level"
            )
        if osm_id:
            zero, model = _from_outline(elements, tags, place.grid)
            how, mapped = ("Outline from OpenStreetMap. Heights are a guess.", _known("recorded", "openstreetmap"))
            evidence = {"position": mapped, "outline": mapped, "heights": {"basis": "guess"}, "details": {"basis": "guess"}}
        else:
            zero, model = place.grid.to_grid(at[::-1]), _block()
            how = "A plain block to begin with."
            evidence = {name: {"basis": "guess"} for name in ("position", "outline", "heights", "details")}
    properties = {"name": tags.get("name", name.replace("-", " ").capitalize())}
    if osm_id:
        properties["openmap_local" if unmapped else "osm"] = osm_id
    if entries := osm.listing(tags):
        properties["listing"] = entries
    if "wikidata" in tags:
        properties["wikidata"] = tags["wikidata"]
    properties |= {tag: tags[tag] for tag in KEPT_TAGS if tag in tags}
    if "start_date" in properties:
        evidence["start_date"] = _known("recorded", "openstreetmap")
    if "architect" in properties:
        evidence["architect"] = _known("recorded", "openstreetmap")
    properties |= {"ele": round(float(ground), 2), "how": how, "evidence": evidence}
    feature = {
        "type": "Feature",
        "format": newest("building"),
        "id": name,
        "geometry": {"type": "Point", "coordinates": place.grid.to_lonlat(zero)},
        "properties": properties,
        "model": {"file": f"{name}.scad", "turn": model["turn"]},
    }
    path.parent.mkdir(exist_ok=True)
    path.with_suffix(".scad").write_text(_as_openscad(properties["name"], model["parts"]), encoding="utf-8")
    _write(path, feature)
    return path


def _survey_of(place):
    """The laser survey that the place's datapackage.json names."""
    return next((source["name"] for source in place.package["sources"] if source["name"] in LASER), LASER[0])


def _known(basis, source):
    return {"basis": basis, "sources": [source]}


def _as_openscad(name, parts):
    """The shape file for some plain blocks."""
    lines = [f"// {name}. Lengths are in metres, and zero is the ground at the point in the building file.", ""]
    lines += ["use <openheritage-1.scad>", ""]
    return "\n".join([*lines, *(line for part in parts for line in _block_as_openscad(part)), ""])


def _block_as_openscad(p):
    shape = p["shape"]
    if shape == "chimney":
        (x, y), (low, high) = p["at"], p["z"]
        return [f"translate({_numbers([x, y, low])}) chimney([0.9, 0.7], {_number(high - low)});"]
    if shape in ("house", "shed"):
        corners = f"{_numbers(p['from'])}, {_numbers(p['to'])}"
        base, first, second = p["z"]
        looks = f'walls = "{p["walls"]}", roof = "{p["roof"]}"'
        if shape == "house":
            extra = "".join(f", {k} = {json.dumps(v)}" for k, v in (("along", p.get("ridge")), ("hip", p.get("hip"))) if v)
            return [f"house({corners}, {_number(first)}, {_number(second)}, {looks}{extra}, base = {_number(base)});"]
        up = ("-" if first > second else "") + p.get("slope", "x")
        low, high = sorted((first, second))
        return [f'lean_to({corners}, {_number(low)}, {_number(high)}, {looks}, up = "{up}", base = {_number(base)});']
    if shape == "box":
        (*low, base), (*high, height) = p["from"], p["to"]
        outline, material = ([low, [high[0], low[1]], high, [low[0], high[1]]], p["material"])
    else:
        outline, (base, height), material = p["outline"], p["z"], p["material"]
    if p.get("top", material) == material and shape == "box":
        return [f'material("{material}") box({_numbers(p["from"])}, {_numbers(p["to"])});']
    lines, top = ([f"outline = [{', '.join(map(_numbers, outline))}];"], p.get("top") or material)
    for looks, low, high in ((material, base, height - SKIN), (top, height - SKIN, height)):
        lines.append(
            f'material("{looks}") translate([0, 0, {_number(low)}]) linear_extrude({_number(high - low)}) polygon(outline);'
        )
    return ["union() {", *(f"  {line}" for line in lines), "}"]


def _number(value):
    return f"{round(float(value), 3):g}"


def _numbers(values):
    return f"[{', '.join(map(_number, values))}]"


def _from_openstreetmap(place, osm_id):
    """The tags of an object, and everything it is made of."""
    if taken := next((b for b in place.buildings if osm_id in b.outlines), None):
        raise Problem(f"{osm_id} is {taken.tags['name']}, which has a file already: {taken.path}")
    if osm_id.startswith("os-"):
        return {}, []
    if not re.fullmatch(r"[nwr][1-9]\d*", osm_id):
        raise Problem(
            f"{osm_id} isn't an OpenStreetMap id. They look like w135475998: n, w or r for node, way or relation, then the number"
        )
    elements = osm.elements(osm_id)
    if elements is None:
        raise Problem(f"{osm_id} isn't on OpenStreetMap")
    return next(e for e in elements if e["type"][0] + str(e["id"]) == osm_id).get("tags", {}), elements


def _block():
    block = {"shape": "box", "from": [-1, -1, -FOOTING], "to": [1, 1, 2], "material": "stone"}
    return {"turn": 0, "parts": [block]}


def _from_survey(features, grid):
    x, y, turn, parts = survey_shapes.building(features, grid)
    ground = features[0]["properties"]["ele"]
    for part in parts:  # surveyed heights are above the sea, and a building file's are above its own ground
        if "z" in part:
            part["z"] = [round(z - ground, 3) for z in part["z"]]
        else:
            part["from"][2], part["to"][2] = (round(part[end][2] - ground, 3) for end in ("from", "to"))
    return (x, y), ground, {"turn": round(float(turn), 2), "parts": parts}


def _from_outline(elements, tags, grid):
    nodes = {e["id"]: (e["lon"], e["lat"]) for e in elements if e["type"] == "node"}
    ways = [e["nodes"] for e in elements if e["type"] == "way"]
    rings = [grid.to_grid([nodes[n] for n in way]) for way in ways if way[0] == way[-1] and len(way) > 3]
    if not rings:
        return grid.to_grid(next(iter(nodes.values()))), _block()
    outline = Polygon(max(rings, key=lambda ring: Polygon(ring).area))
    corners = np.array(outline.minimum_rotated_rectangle.exterior.coords)
    sides = np.diff(corners, axis=0)
    longest = sides[np.hypot(*sides.T).argmax()]
    angle = np.arctan2(longest[1], longest[0])
    angle -= np.pi * round(angle / np.pi)  # a quarter turn at most either way
    zero = corners[:-1].mean(0)
    into = np.array([[np.cos(angle), np.sin(angle)], [-np.sin(angle), np.cos(angle)]])
    ring = np.round((np.array(outline.exterior.coords) - zero) @ into.T, 2)
    walls = WALLS.get(tags.get("building:material"), "stone")
    eaves = float(tags.get("building:levels", 2)) * STOREY if tags.get("building:levels", "2").isdigit() else 2 * STOREY
    if survey_shapes.is_rectangle(ring, 0.6):
        low, high = ring.min(0).tolist(), ring.max(0).tolist()
        ridge = eaves + round((high[1] - low[1]) * 0.4, 1)
        part = {"shape": "house", "from": low, "to": high, "z": [-FOOTING, eaves, ridge], "walls": walls, "roof": "slate"}
    else:
        part = {"shape": "prism", "outline": ring[:-1].tolist(), "z": [-FOOTING, eaves], "material": walls, "top": "lead"}
    return zero, {"turn": round(float(np.degrees(angle)), 2), "parts": [part]}


def _write(path, value):
    path.write_text(as_text(value) + "\n", encoding="utf-8")
