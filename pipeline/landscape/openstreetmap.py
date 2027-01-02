"""Our own copy of OpenStreetMap, cut into squares, so that making many places doesn't lean on the free servers.

`python3 -m pipeline.landscape.openstreetmap <folder>` downloads the whole United Kingdom from Geofabrik and cuts out the
squares that have a place in them. It needs osmium-tool. With `--send` it puts the squares that are in the folder on R2
instead. The OpenStreetMap workflow does both, and the fetch step reads the squares that a place touches.
"""

import json
import math
import subprocess
import sys
from datetime import datetime
from itertools import batched
from pathlib import Path

from ..place import place_list
from ..shapes import Problem
from .web import CUT_OFF, ask, save

COUNTRY = "https://download.geofabrik.de/europe/united-kingdom-latest.osm.pbf"
FOLDER = "sources/openstreetmap"
OURS = f"https://files.openheritage.uk/{FOLDER}/"
WEST, SOUTH, WIDE, TALL = -9.0, 49.0, 12.0, 12.0  # degrees. Everything is inside this
DEPTH = 5  # how many times it is cut into quarters. A square ends up about 25 km by 42 km
NEAR = 0.06, 0.04  # degrees of longitude and latitude around a place that its squares have to cover, about 4 km


def name_of(depth, column, row):
    return f"{depth}-{column}-{row}.osm.pbf"


def box_of(depth, column, row):
    """The west, south, east and north of a square."""
    wide, tall = WIDE / 2**depth, TALL / 2**depth
    west, south = WEST + column * wide, SOUTH + row * tall
    return west, south, west + wide, south + tall


def squares(box):
    """The squares that a box of longitudes and latitudes touches, as (column, row)."""
    west, south, east, north = box
    wide, tall = WIDE / 2**DEPTH, TALL / 2**DEPTH
    columns = range(math.floor((west - WEST) / wide), math.floor((east - WEST) / wide) + 1)
    rows = range(math.floor((south - SOUTH) / tall), math.floor((north - SOUTH) / tall) + 1)
    return [(column, row) for column in columns for row in rows]


# Cutting


def wanted():
    """Every square that has a place in it or close by."""
    found = set()
    for place in place_list().values():
        longitude, latitude = place["geometry"]["coordinates"]
        across, up = NEAR
        found.update(squares((longitude - across, latitude - up, longitude + across, latitude + up)))
    return found


def cut(whole, folder, needed):
    """Cuts a file into quarters, those into quarters, and so on.

    osmium needs 4 GB of memory for each piece that it writes at once, however small, so it writes two at a time.
    """
    parents = {(0, 0): whole}
    for depth in range(1, DEPTH + 1):
        up = DEPTH - depth
        children = sorted({(column >> up, row >> up) for column, row in needed})
        made = {}
        for parent, path in parents.items():
            mine = [child for child in children if (child[0] >> 1, child[1] >> 1) == parent]
            pieces = [{"output": name_of(depth, *child), "bbox": box_of(depth, *child)} for child in mine]
            plan = folder / "plan.json"
            for pair in batched(pieces, 2):
                plan.write_text(json.dumps({"directory": str(folder), "extracts": pair}), encoding="utf-8")
                subprocess.run(["osmium", "extract", "--overwrite", "--no-progress", "--config", plan, path], check=True)
            plan.unlink()
            made |= {child: folder / name_of(depth, *child) for child in mine}
            if path != whole:
                path.unlink()
        print(f"{len(made)} squares of {WIDE / 2**depth:.3g} by {TALL / 2**depth:.3g} degrees", flush=True)
        parents = made


def make(folder):
    folder.mkdir(parents=True, exist_ok=True)
    whole = folder / "united-kingdom.osm.pbf"
    save(COUNTRY, whole)
    date = subprocess.run(
        ["osmium", "fileinfo", "--get", "header.option.osmosis_replication_timestamp", whole],
        check=True,
        capture_output=True,
        text=True,
    ).stdout.strip()
    needed = wanted()
    cut(whole, folder, needed)
    whole.unlink()
    index = {"date": date[:10], "squares": sorted(name_of(DEPTH, *each) for each in needed)}
    (folder / "index.json").write_text(json.dumps(index), encoding="utf-8")


def send(folder):
    """Puts the squares on R2, and then the list of them, so that nobody is sent to a square that isn't there yet."""
    from ..publish import BRIEFLY, HOUR, Bucket

    bucket = Bucket()
    squares_ = sorted(folder.glob("*.osm.pbf"))
    for path in squares_:
        bucket.write(f"{FOLDER}/{path.name}", path.read_bytes(), HOUR)
    bucket.write(f"{FOLDER}/index.json", (folder / "index.json").read_bytes(), BRIEFLY)
    print(f"{len(squares_)} squares sent, {sum(path.stat().st_size for path in squares_) / 1e9:.1f} GB")


# Reading


def read(box, downloads, only_water=False):
    """What Overpass would answer for a box, or None if our copy doesn't cover it. Squares are kept in `downloads`."""
    try:
        index = json.loads(ask(OURS + "index.json", tries=1))
    except CUT_OFF:  # nobody has made a copy yet, or it can't be reached
        return None
    names = [name_of(DEPTH, *each) for each in squares(box)]
    if not set(names) <= set(index["squares"]):
        return None
    paths = [downloads / f"{index['date']}-{name}" for name in names]
    for name, path in zip(names, paths):
        if not path.exists():
            path.parent.mkdir(parents=True, exist_ok=True)
            save(f"{OURS}{name}?v={index['date']}", path)
    print(f"  OpenStreetMap as it was on {datetime.fromisoformat(index['date']):%-d %B %Y}")
    return {"date": index["date"], "elements": (water if only_water else elements)(paths, box)}


def elements(paths, box):
    """The nodes in a box, every way that touches it, whole, and the relations that have any of those in them."""
    try:
        import osmium
    except ImportError:
        raise Problem("osmium can't be found. Run: pip install -r requirements-landscape.txt") from None
    west, south, east, north = box
    nodes, ways, relations = {}, {}, {}
    for path in paths:
        for node in osmium.FileProcessor(path, osmium.osm.NODE):
            if west <= node.lon <= east and south <= node.lat <= north:
                nodes[node.id] = _node(node)
    for path in paths:
        for way in osmium.FileProcessor(path, osmium.osm.WAY):
            if any(each.ref in nodes for each in way.nodes):
                ways[way.id] = {"type": "way", "id": way.id, "nodes": [each.ref for each in way.nodes], "tags": dict(way.tags)}
    outside = {ref for way in ways.values() for ref in way["nodes"]} - nodes.keys()
    kinds = {"n": "node", "w": "way", "r": "relation"}
    for path in paths:
        for thing in osmium.FileProcessor(path, osmium.osm.NODE | osmium.osm.RELATION):
            if thing.is_node():
                if thing.id in outside:
                    nodes[thing.id] = _node(thing)
            elif any(each.ref in {"n": nodes, "w": ways, "r": relations}[each.type] for each in thing.members):
                members = [{"type": kinds[each.type], "ref": each.ref, "role": each.role} for each in thing.members]
                relations[thing.id] = {"type": "relation", "id": thing.id, "members": members, "tags": dict(thing.tags)}
    return [*nodes.values(), *ways.values(), *relations.values()]


def water(paths, box):
    """Only the lakes and rivers that reach into a box, whole. A box of this size would have millions of other nodes."""
    try:
        import osmium
    except ImportError:
        raise Problem("osmium can't be found. Run: pip install -r requirements-landscape.txt") from None
    west, south, east, north = box
    nodes, ways, relations = {}, {}, {}
    for path in paths:
        for thing in osmium.FileProcessor(path, osmium.osm.RELATION).with_filter(osmium.filter.TagFilter(("natural", "water"))):
            if thing.is_relation():
                members = [{"type": "way", "ref": each.ref, "role": each.role} for each in thing.members if each.type == "w"]
                relations[thing.id] = {"type": "relation", "id": thing.id, "members": members, "tags": dict(thing.tags)}
    edges = {each["ref"] for relation in relations.values() for each in relation["members"]}
    for path in paths:
        for only in (osmium.filter.TagFilter(("natural", "water"), ("waterway", "river")), osmium.filter.IdFilter(edges)):
            for way in osmium.FileProcessor(path, osmium.osm.WAY).with_filter(only):
                if way.is_way():
                    ways[way.id] = {"type": "way", "id": way.id, "nodes": [each.ref for each in way.nodes], "tags": dict(way.tags)}
    wanted = {ref for way in ways.values() for ref in way["nodes"]}
    for path in paths:
        for node in osmium.FileProcessor(path, osmium.osm.NODE).with_filter(osmium.filter.IdFilter(wanted)):
            if node.is_node():
                nodes[node.id] = {"type": "node", "id": node.id, "lon": node.lon, "lat": node.lat}
    near = {ref for ref, node in nodes.items() if west <= node["lon"] <= east and south <= node["lat"] <= north}
    close = {ref for ref, way in ways.items() if not near.isdisjoint(way["nodes"])}
    relations = {ref: each for ref, each in relations.items() if not close.isdisjoint(m["ref"] for m in each["members"])}
    close |= {each["ref"] for relation in relations.values() for each in relation["members"]}
    ways = {ref: way for ref, way in ways.items() if ref in close}
    used = {ref for way in ways.values() for ref in way["nodes"]}
    return [*(node for ref, node in nodes.items() if ref in used), *ways.values(), *relations.values()]


def _node(node):
    return {"type": "node", "id": node.id, "lon": node.lon, "lat": node.lat, "tags": dict(node.tags)}


if __name__ == "__main__":
    (send if "--send" in sys.argv else make)(Path(sys.argv[1]))
