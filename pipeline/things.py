"""Every building, garden and walk that has an address of its own, for the site's search.

Each place's own files say everything about them, but a search can't read hundreds of files, so this is one list with only
what is searched for or shown. It comes from git, so a change to it doesn't mean building any place again.
"""

import json

from shapely.geometry import shape

from .dates import in_words, when
from .place import is_viewpoint

NAME = "things.json"
KEPT = ("name", "description", "architect", "artist_name", "listing")
KINDS = ("building", "historic", "man_made", "amenity", "natural", "memorial")  # OpenStreetMap tags that say what it is
VAGUE = {"yes", "no", "building"}  # and values of them that don't


def things(place, there):
    """What is in one place. `there` has the ids that are published, with `walk/` before those of walks."""
    drawn = [_thing(b.id, b.feature, b.former) for b in place.buildings]
    others = [_thing(f["id"], f, False) for f in place.guide]
    walks = [{"id": f"walk/{walk['id']}", "name": walk["name"], "kind": "walk"} for walk in place.settings.get("walks", [])]
    return [thing for thing in sorted([*drawn, *others, *walks], key=lambda thing: thing["name"]) if thing["id"] in there]


def _thing(name, feature, former):
    tags = feature["properties"]
    middle = shape(feature["geometry"]).representative_point().coords[0]
    thing = {"id": name, "at": [round(value, 6) for value in middle[:2]], **{key: tags[key] for key in KEPT if key in tags}}
    words = [tags[key].replace("_", " ").replace(";", " ") for key in KINDS if tags.get(key, "yes") not in VAGUE]
    if "bridge" in tags:
        words = ["bridge", *words]
    if is_viewpoint(tags):
        words = ["viewpoint"]
    if words:
        thing["kind"] = " ".join(dict.fromkeys(words))
    if "start_date" in tags:
        thing["date"] = in_words(tags["start_date"])
    if former:
        thing["former"] = f"{tags['end'].capitalize()} {when(tags['end_date'])}"
    return thing


def packed(found):
    """The file, from the things in each place by its id."""
    return json.dumps(found, ensure_ascii=False, separators=(",", ":")).encode()
