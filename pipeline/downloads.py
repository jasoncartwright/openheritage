"""Plain data files for other people's maps and programs. openheritage.uk/data says what is in each.

They are GeoJSON or JSON, use longitude and latitude, and carry their own licence and credit. The shapes a building is
drawn with are left out: those are in the .glb files, or in git for anyone who wants to change them.
"""

import base64
import json
import shutil

import numpy as np

from .identifiers import published, with_urls
from .inside import drawn_in
from .markdown import facts_with_addresses, with_addresses
from .outline import outline, surveyed
from .place import (
    DATA,
    PLACES,
    Library,
    guesses,
    is_viewpoint,
    organisations,
    place_list,
    read,
    read_package,
    sources_in,
    viewpoint,
)

SITE = "https://openheritage.uk"
LICENCE = {
    "licence": "Open Database License 1.0",
    "licence_url": "https://opendatacommons.org/licenses/odbl/1-0/",
}
FILES = {
    "buildings.geojson": "Buildings that stand today",
    "former-buildings.geojson": "Buildings that are no longer there, with what happened to them",
    "guide.geojson": "Gardens, avenues, lakes and views",
    "plants.geojson": "Every tree and plant, and how sure we are of each",
    "credits.json": "Sources, photographs and their licences",
    "history.json": "Every change to the model, when it was made and by whom",
    "buildings.glb": "3D model of the buildings that stand today",
    "former-buildings.glb": "3D model of the buildings that are no longer there",
    "scans.glb": "3D scans of buildings by other people, each under its own licence",
}
STANDING, FORMER, SCANS = "buildings.glb", "former-buildings.glb", "scans.glb"
ONLY_FOR_OUR_MAP = ("group", "view", "ground_view", "label_height")  # but a viewpoint keeps the first two
ROUTE = "The line follows the paths that OpenStreetMap volunteers have recorded for this route. Check signs on the ground."
MAPPED = {"outline": {"basis": "recorded", "sources": ["openstreetmap"]}}
MEASURED = "The shape comes from an outline on {} and a laser survey."
MAPS = {"osm": "OpenStreetMap", "openmap_local": "Ordnance Survey's OpenMap Local"}

# How sure we are of a plant, by its number in landscape/plants.json
KNOWN = (
    ("recorded", "Its kind is recorded in OpenStreetMap, a list of trees or a photograph. Its place and size are measured."),
    ("recorded for the wood", "Its kind is the main one recorded for this block of wood, or this part of a garden. Its place and size are measured."),
    ("not recorded", "Its place and size are measured. Its kind isn't known beyond broadleaved or conifer."),
    ("recorded for the garden", "The garden is known to grow it. Its place is a guess."),
    ("guessed", "Its kind and place are both a guess at typical planting."),
)


def schema_link(name):
    """The first field of every file: where to find the JSON Schema that it follows. publish.py puts them there."""
    return {"$schema": f"{SITE}/schema/{name}.json"}


def write_downloads(folder, place):
    """Write a place's data files, except its plants and walks, and return their paths."""
    standing, former, things = [], [], {}
    for building in place.buildings:
        things[building.id] = feature = _with_links(place, building.id, _building(place, building))
        if "model" in feature["properties"]:
            feature["properties"]["model_url"] = _address(place, SCANS if building.scan else FORMER if building.former else STANDING)
        (former if building.former else standing).append(feature)
    drawn = {osm for b in place.buildings for osm in b.outlines}
    standing += [_surveyed(osm, parts) for osm, parts in place.surveyed.items() if osm not in drawn]
    guide = [_with_links(place, f["id"], f | {"properties": _known(place, f, guesses(f["properties"]))}) for f in place.guide]
    things |= {feature["id"]: feature for feature in guide}
    return [
        _write(folder / "place.json", about(place)),
        _write(folder / "buildings.geojson", collection(place, "buildings.geojson", standing)),
        _write(folder / "former-buildings.geojson", collection(place, "former-buildings.geojson", former)),
        _write(folder / "guide.geojson", collection(place, "guide.geojson", guide)),
        _write(folder / "credits.json", credits(place)),
        *_write_each(folder / "thing", place, things),
    ]


def write_walks(folder, place):
    """Write each walk by itself. The lines to follow are made with the landscape, and what we say about them is in place.json."""
    if not (wanted := place.settings.get("walks")):
        return []
    routes = {route["id"]: route for route in read(folder / "walks.json")}
    walks = {}
    for walk in wanted:
        if route := routes.get(walk["osm"]):
            lines = [np.reshape(part, (-1, 2)) + place.settings["origin"] for part in route["parts"]]
            facts = published({key: walk[key] for key in ("name", "osm", "laps") if key in walk})
            facts |= {"full_name": route["full"], "distance": walk.get("distance", route["km"]), "mapped_distance": route["km"]}
            walks[walk["id"]] = _with_links(
                place,
                f"walk/{walk['id']}",
                {
                    "type": "Feature",
                    "id": walk["id"],
                    "geometry": {
                        "type": "MultiLineString",
                        "coordinates": [np.round(place.grid.to_lonlat(line), 6).tolist() for line in lines],
                    },
                    "properties": facts | {"how": ROUTE, "evidence": MAPPED, "guessed": [], "sources": ["openstreetmap"]},
                },
            )
    return _write_each(folder / "walk", place, walks)


def _write_each(folder, place, features):
    """Write each of these as a file by itself, with everything needed to use it without the others."""
    shutil.rmtree(folder, ignore_errors=True)  # so that nothing is left under a name that has changed
    folder.mkdir()
    return [_write(folder / f"{name}.json", alone(place, feature)) for name, feature in features.items()]


def alone(place, feature):
    """A feature as it is in the file it came from, with its place, its licence and the sources and photographs it names."""
    tags = feature["properties"]
    return {
        **schema_link("feature"),
        "type": "Feature",
        "url": tags["url"],
        "json_url": tags["json_url"],
        **({"model_url": tags["model_url"]} if "model_url" in tags else {}),
        "place": {"id": place.slug, "name": place.facts["properties"]["name"], **_links(place.slug)},
        **_licence(place),
        "id": feature["id"],
        "geometry": feature["geometry"],
        "properties": {key: value for key, value in tags.items() if key not in ("url", "json_url", "model_url")},
        "sources": [source for source in place.package["sources"] if source["name"] in tags["sources"]],
        "photos": _photos(place, tags.get("photos", [])),
    }


def write_plants(folder, place):
    """Write the plants as GeoJSON, from the packed form that the map reads."""
    packed = read(folder / "plants.json")
    column = {name: np.frombuffer(base64.b64decode(packed[name]), kind) for name, kind in _PACKED.items()}
    corner = np.add(place.settings["origin"], (packed["west"], packed["south"]))
    step = packed.get("step", 0.1)  # metres. A landscape made before 2027 doesn't say
    at = np.round(place.grid.to_lonlat(np.stack([column["x"], column["y"]], -1) * step + corner), 6).tolist()
    kinds = [_kind(name, place.library.plants[name]) for name in packed["kinds"]]
    features = [
        {
            "type": "Feature",
            "geometry": {"type": "Point", "coordinates": point},
            "properties": {**kinds[kind], "height": height, "spread": spread, "known": KNOWN[basis][0]},
        }
        for point, kind, height, spread, basis in zip(
            at,
            column["kind"],
            np.round(column["h"] / 20, 1).tolist(),
            np.round(column["r"] / 20, 1).tolist(),  # it is packed as a radius, 40 to the metre
            column["basis"],
        )
    ]
    whole = collection(place, "plants.geojson", features, known=dict(KNOWN))
    return _write(folder / "plants.geojson", whole)


_PACKED = {"x": "<u2", "y": "<u2", "h": "<u2", "r": "<u2", "kind": "u1", "basis": "u1"}


def every_place(shown):
    """The list of every place, with the address of the data for each one that is `shown` on the map, in its own model or another's."""
    features, inside = [], drawn_in(shown)
    for slug, feature in place_list().items():
        if slug in shown:
            modelled = _links(slug) | area(feature["properties"], read(PLACES / slug / "place.json"))
        else:
            modelled = _links(slug) | {"model_in": _model_in(*inside[slug])} if slug in inside else {}
        features.append(feature | {"properties": _with_names(feature["properties"]) | modelled})
    top = {"type": "FeatureCollection", "url": f"{SITE}/places.geojson", **LICENCE, "attribution": attribution(f"{SITE}/sources")}
    return _dump({**schema_link("places"), **top, "features": features})


def _model_in(slug, thing):
    """The place whose model another place is drawn in, and what it is called there."""
    name = place_list()[slug]["properties"]["name"]
    return {"place": slug, "name": name, "thing": thing, "json_url": _links(f"{slug}/{thing}")["json_url"]}


def every_organisation():
    """The bodies that look after places, with how many places and where."""
    found = []
    for slug, organisation in organisations().items():
        theirs = [f["properties"]["country"] for f in place_list().values() if slug in f["properties"]["organisations"]]
        found.append(with_urls(organisation) | {"places": len(theirs), "countries": sorted(set(theirs))})
    top = {"url": f"{SITE}/organisations.json", **LICENCE, "attribution": attribution(f"{SITE}/sources")}
    return _dump({**schema_link("organisations"), **top, "organisations": found})


def every_plant():
    """The kinds of plant that places are drawn with, by the names that their plants.geojson gives in `kind`."""
    shown = ("vernacularName", "scientificName", "group", "identifiers")
    kinds = [
        {"id": name, **with_urls({key: plant[key] for key in shown if key in plant})} for name, plant in Library().plants.items()
    ]
    top = {"url": f"{SITE}/plants.json", **LICENCE, "attribution": attribution(f"{SITE}/sources")}
    return _dump({**schema_link("plants"), **top, "plants": kinds})


def renamed():
    """The id that each place has now, by every id it used to have, so that its old address still works."""
    return _dump({old: slug for slug, place in place_list().items() for old in place["properties"].get("old_ids", [])})


def _with_names(facts):
    """A place's facts, with the names of who looks after it as well as their ids, so it can be read by itself."""
    return with_urls(facts) | {"operator": [organisations()[slug]["name"] for slug in facts["organisations"]]}


def about(place):
    """One place: its facts, and where to find everything else."""
    longitude, latitude = place.facts["geometry"]["coordinates"]
    things = {f["id"]: f["properties"]["name"] for f in place.guide if not is_viewpoint(f["properties"])}
    viewpoints = {f["id"]: f["properties"]["name"] for f in place.guide if is_viewpoint(f["properties"])}
    return {
        **schema_link("place"),
        "id": place.slug,
        **_with_names(place.facts["properties"]),
        "latitude": latitude,
        "longitude": longitude,
        **_links(place.slug),
        **_models(place),
        **area(place.facts["properties"], place.settings),
        "things": _list(place, things | {b.id: b.tags["name"] for b in place.buildings}),
        "walks": _list(place, {f"walk/{w['id']}": w["name"] for w in place.settings.get("walks", [])}),
        **({"viewpoints": _list(place, viewpoints)} if viewpoints else {}),
        "files": {name: {"title": title, "url": _address(place, name)} for name, title in FILES.items() if _has(place, name)},
        **_licence(place),
    }


def credits(place):
    """The sources, and the photographs that buildings give the ids of."""
    return {
        **schema_link("credits"),
        "url": _address(place, "credits.json"),
        **_licence(place),
        "sources": place.package["sources"],
        "photos": _photos(place, place.photos),
    }


def _list(place, names):
    """Things that have pages of their own, by the end of their address."""
    return [{"name": name, **_links(f"{place.slug}/{address}")} for address, name in sorted(names.items())]


def _photos(place, ids):
    return [
        {"id": row["id"], "title": row["title"], "creator": row["creator"], "license": row["license"], "url": row["source"]}
        for row in (place.photos[name] for name in ids)
    ]


def collection(place, name, features, **extra):
    top = {"type": "FeatureCollection", "url": _address(place, name), **_licence(place), **extra}
    # The features are last, so that a person who opens the file sees the licence first
    return {**schema_link("features"), **top, "features": features}


def attribution(page):
    """What to write beside anything made from these files. `page` lists every source, with the credit that each one asks for."""
    return f"© OpenHeritage contributors, {page}"


def _building(place, building):
    properties = _known(place, building.feature, building.guessed)
    if building.parts:
        properties["parts"] = [published(facts_with_addresses(place, part)) for part in building.parts.values()]
    measured = any(map(place.survey_of, building.outlines))
    if building.model or measured:
        node = building.id if measured or not building.on_top else f"{building.id}/details"  # as scene.py names them
        properties |= {"how": properties.get("how", MEASURED.format(MAPS["osm"])), "model": node}
    return {"type": "Feature", "id": building.slug, "geometry": outline(place, building), "properties": properties}


def _surveyed(osm, parts):
    """An ordinary building, whose blocks and chimneys become one outline and a few facts."""
    blocks = [f["properties"] for f in parts if f["properties"]["building:part"] == "yes"]
    ground = min(tags["ele"] for tags in blocks)
    kind = "osm" if "osm" in blocks[0] else "openmap_local"
    facts = {kind: osm, "ele": ground, "height": round(max(t["ele"] + t["height"] for t in blocks) - ground, 1)}
    for tag in ("building:material", "roof:material", "roof:shape"):
        facts[tag] = ";".join(dict.fromkeys(tags[tag] for tags in blocks))
    guessed = ["Height"] if any(tags.get("source:height") == "assumed" for tags in blocks) else []
    guessed.append("Colours, windows and doors")  # houses.py chooses them
    return {
        "type": "Feature",
        "id": osm,
        "geometry": surveyed(parts),
        "properties": published(facts) | {"how": MEASURED.format(MAPS[kind]), "guessed": guessed, "model": osm},
    }


def _kind(name, plant):
    names = {key: plant[key] for key in ("vernacularName", "scientificName") if plant.get(key)}
    return {"kind": name, **names}


def _known(place, feature, guessed):
    """The facts about something, with short lists of what is a guess and of every source."""
    facts = published(_public(facts_with_addresses(place, feature["properties"])))
    guessed = [with_addresses(place, guess) for guess in guessed]
    return facts | {"guessed": guessed, "sources": list(dict.fromkeys(sources_in(feature)))}


def _public(tags):
    known = {key: value for key, value in tags.items() if key not in ONLY_FOR_OUR_MAP}
    return known | {"group": tags["group"], "view": viewpoint(tags["view"])} if is_viewpoint(tags) else known


def _has(place, name):
    if name == SCANS:
        return any(b.scan for b in place.buildings)
    if not name.startswith("former"):
        return True
    # Something that has gone can be known about without being drawn
    return any(b.former and (b.model or name != FORMER) for b in place.buildings)


def _links(slug):
    return {"url": f"{SITE}/place/{slug}", "json_url": f"{SITE}/place/{slug}.json"}


def _models(place):
    """The addresses of a place's 3D models: what stands today, and what has gone if there is any."""
    models = {"model_url": STANDING, "former_model_url": FORMER, "scans_url": SCANS}
    return {key: _address(place, name) for key, name in models.items() if _has(place, name)}


def area(facts, settings):
    """A place's `area` from the list, with the ground that its model covers: its whole `extent`, with any sea in it."""
    west, south, east, north = settings["extent"]
    return {"area": facts.get("area", {}) | {"model": round((east - west) * (north - south))}}


def _with_links(place, address, feature):
    """A feature that has a page of its own, with the addresses of that and of its data."""
    return feature | {"properties": feature["properties"] | _links(f"{place.slug}/{address}")}


def _licence(place):
    return {**LICENCE, "attribution": attribution(_address(place, "sources"))}


def _address(place, name):
    return f"{SITE}/place/{place.slug}/{name}"


def _write(path, value):
    path.write_bytes(_dump(value))
    return path


def _dump(value):
    return json.dumps(value, ensure_ascii=False, separators=(",", ":")).encode()
