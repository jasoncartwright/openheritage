"""The official boundaries of places: scheduled monuments, and registered parks and gardens.

A place has its number on one of these lists in its `identifiers`. Its boundary is the ground that the law or the register
covers, which can be more or less than visitors see. areas.py measures it as the `site` of the place.

A place is left out if it has several of these numbers, if another place has the same one, or if its boundary is in several
pieces. Northern Ireland's list gives no way to go from our numbers to its boundaries.
"""

import json
import urllib.parse
from collections import Counter

from shapely.geometry import Point, shape

from .identifiers import MONUMENT, PARK
from .landscape.web import ask

ENGLAND = "https://services-eu1.arcgis.com/ZOdPfBS3aqqDYPUQ/arcgis/rest/services/National_Heritage_List_for_England_NHLE_v02_VIEW/FeatureServer/"
SCOTLAND = "https://inspire.hes.scot/arcgis/rest/services/HES/HES_Designations/MapServer/"
WALES = "https://datamap.gov.wales/geoserver/ows"
LISTS = {  # where each list is, and the field with its numbers
    ("nhle", MONUMENT): (ENGLAND + "6", "ListEntry", "{}"),
    ("nhle", PARK): (ENGLAND + "7", "ListEntry", "{}"),
    ("hes", MONUMENT): (SCOTLAND + "5", "DES_REF", "'{}'"),
    ("hes", PARK): (SCOTLAND + "4", "DES_REF", "'{}'"),
}
SOURCES = {"nhle": "National Heritage List for England", "hes": "Historic Environment Scotland", "cadw": "Cadw"}
AT_ONCE = 50  # numbers in one question
NEAR = 0.0009  # degrees, about 100 m, from the place to its boundary
NOT_IT = {  # places whose boundary is of something bigger, or only of a part
    "acton-burnell-castle": "the park round it",
    "bembridge-fort-and-downs": "the fort without the downs",
    "chester-castle-agricola-tower-and-castle-walls": "part of the castle",
    "chester-roman-amphitheatre": "half of it",
    "chisbury-chapel": "the hillfort that it stands in",
    "cliffords-tower": "the whole of York Castle",
    "dunster-castle-and-watermill": "the castle without the mill",
    "farnham-castle-keep": "the whole castle",
    "glastonbury-tor": "only the top of the hill",
    "hadrians-wall-black-carts-turret": "a long stretch of the wall",
    "hadrians-wall-temple-of-mithras-carrawburgh": "the fort and a long stretch of the wall",
    "howden-minster": "only the ruined part",
    "lexden-earthworks-and-bluebottle-grove": "only the middle of the dyke",
    "lodge-park-and-sherborne-park-estate": "only Lodge Park",
    "nine-ladies-stone-circle": "the whole of Stanton Moor",
    "sherborne-old-castle": "the park of the new castle",
    "silchester-roman-city-walls-and-amphitheatre": "the whole Roman town and more round it",
    "st-machars-cathedral-transepts": "the whole cathedral and its graveyard",
    "the-great-hall-winchester": "the whole castle",
    "twthill-castle-motte": "land added to the first boundary",
    "waltham-abbey-gatehouse-and-bridge": "the whole abbey",
    "westonbirt-arboretum": "the house and its park as well",
    "white-horse-hill": "only the figure of the horse",
}


def boundaries(features):
    """The boundary of each place that has one clear one, by the place's id, with the list that it is from."""
    entries = {f["id"]: _entries(f["properties"]) for f in features}
    used = Counter(entry for some in entries.values() for entry in some)
    wanted = {slug: some[0] for slug, some in entries.items() if len(some) == 1 and used[some[0]] == 1 and slug not in NOT_IT}
    found = _ask(set(wanted.values()))
    at = {f["id"]: Point(f["geometry"]["coordinates"]) for f in features}
    chosen = {}
    for slug, entry in wanted.items():
        pieces = found.get(entry, [])
        if len(pieces) == 1 and pieces[0].distance(at[slug]) < NEAR:
            chosen[slug] = pieces[0], SOURCES[entry[0]]
    return chosen


def _entries(facts):
    ids = facts.get("identifiers", [])
    return [(entry["scheme"], entry["type"], entry["id"]) for entry in ids if entry.get("type") in (MONUMENT, PARK)]


def _ask(entries):
    """The pieces of each boundary, by the entry they belong to."""
    found = {}
    for (scheme, kind), (address, field, written) in LISTS.items():
        for some in _in_parts(sorted(number for *which, number in entries if which == [scheme, kind])):
            where = f"{field} IN ({','.join(map(written.format, some))})"
            query = {"where": where, "outFields": field, "outSR": 4326, "f": "geojson"}
            for feature in _features(address + "/query", query):
                _keep(found, (scheme, kind, str(feature["properties"][field])), feature)
    for some in _in_parts(sorted(number for scheme, kind, number in entries if (scheme, kind) == ("cadw", MONUMENT))):
        where = " OR ".join(f"SAMNumber LIKE '{number}%'" for number in some)  # they have spaces after them
        query = {"service": "WFS", "version": "2.0.0", "request": "GetFeature", "typeNames": "inspire-wg:Cadw_SAM"}
        query |= {"outputFormat": "application/json", "srsName": "EPSG:4326", "CQL_FILTER": where}
        for feature in _features(WALES, query):
            _keep(found, ("cadw", MONUMENT, feature["properties"]["SAMNumber"].strip()), feature)
    return found


def _in_parts(numbers):
    return [numbers[start : start + AT_ONCE] for start in range(0, len(numbers), AT_ONCE)]


def _features(address, query):
    data = urllib.parse.urlencode(query).encode()
    return json.loads(ask(address, data, "application/x-www-form-urlencoded"))["features"]


def _keep(found, entry, feature):
    whole = shape(feature["geometry"]).buffer(0)
    found.setdefault(entry, []).extend(getattr(whole, "geoms", [whole]))
