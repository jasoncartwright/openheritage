"""Builds what the map and other people download. Nothing here is kept in git."""

import json

import numpy as np

from .uses import shared
from .downloads import MEASURED, SITE, attribution, write_downloads
from .gltf import PICTURES, kind_of, write_glb
from .markdown import with_addresses
from .nearby import simpler
from .outline import outlines
from .page import make_page, write_page
from .pages import write_pages
from .place import PLACES, ROOT, Place
from .scad import shown_colour
from .scene import INSIDE, Scene
from .shapes import Problem

BUILD = ROOT / "build"
CLOSE, SMALL = 2000, 16  # steps to the metre for things under 16 m from their middle, where a centimetre would spoil a carving
NEAR, FAR = (100, 25)  # steps to the metre for features under and over 325 m from their middle
HERE = {"model": ".", "landscape": "landscape", "photo": "photos"}  # where the map finds each kind. publish.py uses other folders
ROUGH = 20  # the same for both, in the model that is only seen from far off
WRAPPED = 32000  # steps across the photograph of a scan
FINE, COARSE = 200, 50  # the same for texture positions, under and over 160


def build(slug):
    """Write one place's files, and say what was written."""
    place = Place(PLACES / slug)
    outlines(place)
    scene = Scene(place).everything()
    _check_named(slug, scene)
    folder = BUILD / slug
    folder.mkdir(parents=True, exist_ok=True)
    page = make_page(place, scene)
    written = [write_page(folder / "page.json", page), write_pages(folder / "pages.json", place, page)]
    written += write_pictures(folder, scene)
    written += write_map_model(folder, scene)
    written += write_near_model(folder, scene, page)
    written += write_downloads(folder, place)
    extras = {
        b.id: {
            "name": b.tags["name"],
            "how": with_addresses(place, b.tags.get("how", MEASURED)),
            "guessed": [with_addresses(place, guess) for guess in b.guessed],
            **b.ids,
        }
        for b in place.buildings
    }
    scans = [b.id for b in place.buildings if b.scan]
    for building in place.buildings:
        if building.scan:
            extras[building.id]["copyright"] = scan_notice(place, building.scan)
    standing = [name for name in dict.fromkeys(scene.mesh.ids) if not name.startswith("former-") and name not in scans]
    former = [name for name in dict.fromkeys(scene.mesh.ids) if name.startswith("former-")]
    for file, wanted in (("buildings.glb", standing), ("former-buildings.glb", former)):
        if wanted:
            write_glb(folder / file, scene, wanted, extras, notice(place))
            written.append(folder / file)
    if scans:
        whose = " ".join(dict.fromkeys(extras[name]["copyright"] for name in scans))
        write_glb(folder / "scans.glb", scene, scans, extras, whose)
        written.append(folder / "scans.glb")
    (folder / "latest.json").write_text(json.dumps(HERE), encoding="utf-8")
    return written


def _check_named(slug, scene):
    """uses.py finds what a place uses by looking for its name, so a material can't be drawn without being named somewhere."""
    drawn = {scene.materials[i] for i in np.unique(scene.mesh.arrays()[2]) if i < len(scene.materials)}  # the rest are scans
    if missed := sorted(drawn - {path.parent.name for path in shared(slug)}):
        raise Problem(f"{slug} uses {', '.join(missed)}, but none of its files has that name written in full")


def notice(place):
    """The licence and credit that every copy of a model carries."""
    return f"Open Database License 1.0. {attribution(f'{SITE}/place/{place.slug}/sources')}"


def scan_notice(place, name):
    """The licence and credit of a scan, which stays under its own."""
    source = next(source for source in place.package["sources"] if source["name"] == name)
    return f"{source['license']}. {source['credit']}"


def write_pictures(folder, scene):
    """The photographs wrapped round scans, in the order that map-model.json names them."""
    for old in folder.glob("scan-*"):
        old.unlink()
    written = []
    for i, picture in enumerate(scene.mesh.pictures):
        written.append(folder / f"scan-{i}{PICTURES[kind_of(picture)]}")
        written[-1].write_bytes(picture)
    return written


def paint(material):
    """What the map draws a material with: a pattern in site/public/js/paint.js, or a plain colour such as "#4d8fb8"."""
    plain = "#" + "".join(f"{round(c * 255):02x}" for c in shown_colour(material))
    return material["extras"].get("paint", plain)


def write_map_model(folder, scene):
    """The compact form the map loads: whole numbers, counted from the middle of each feature.

    map-model.json has the names and what the numbers mean, and map-model.bin has the triangles. site/public/js/mesh.js reads
    them. The order of the triangles is kept, because where two are in the same place, the last is the one that shows.
    """
    model, lists = _numbered(scene, *scene.mesh.arrays())
    model["info"] = scene.info
    if scene.mesh.clocks:
        model["clocks"] = scene.mesh.clocks
    if scene.mesh.movements:
        model["movements"] = scene.mesh.movements
    if scene.mesh.pictures:  # materials with a number after those in `mats`
        model["pictures"] = [f"scan-{i}{PICTURES[kind_of(picture)]}" for i, picture in enumerate(scene.mesh.pictures)]
    return _write_model(folder, "map-model", model, lists)


def write_near_model(folder, scene, page):
    """The same with far less in it, for the map of another place close by, which shows it in the distance.

    near-model.json also says all that the map needs to know of the place by then, so that it reads nothing else about it.
    """
    points, uvs, materials, features = scene.mesh.arrays()
    unseen = [i for i, name in enumerate(scene.mesh.ids) if name.startswith((INSIDE, "former-"))]
    kept = ~np.isin(features, unseen) & (materials < len(scene.materials))  # a scan is one skin with holes in it
    less = simpler(points[kept], uvs[kept], materials[kept], features[kept])
    model, lists = _numbered(scene, *less, far_off=True)
    model["osm"] = {name: about["osm"] for name, about in scene.info.items() if about.get("osm")}
    model |= {name: page[name] for name in ("name", "extent", "frame", "view")}
    return _write_model(folder, "near-model", model, lists)


def _numbered(scene, points, uvs, materials, features, far_off=False):
    """What a model's first file says of the numbers in the second, and the lists that go in that."""
    extras = [scene.place.library.materials[name]["extras"] for name in scene.materials]
    extras += [{}] * len(scene.mesh.pictures)
    repeats = np.array([e.get("metres_per_repeat", (1, 1)) for e in extras]).reshape(-1, 2)[materials]
    uvs = uvs - (np.floor(uvs.min(1) / repeats) * repeats)[:, None]  # whole repeats taken off, so the numbers stay small
    small_points, small_uvs = np.zeros(points.shape, "<i2"), np.zeros(uvs.shape, "<i2")
    frames = []
    for name in range(len(scene.mesh.ids)):
        mine = np.flatnonzero(features == name)
        if not len(mine):
            frames.append([0, 0, 0, NEAR, FINE])
            continue
        corners = points[mine].reshape(-1, 3)
        middle = np.round((corners.min(0) + corners.max(0)) / 2, 2)
        far, wide = np.abs(corners - middle).max(), np.abs(uvs[mine]).max()
        steps = CLOSE if far < SMALL else NEAR if far < 325 else FAR
        fine = CLOSE if wide < SMALL else FINE if wide < 160 else COARSE
        if materials[mine[0]] >= len(scene.materials):
            fine = WRAPPED
        if far_off:
            steps = fine = ROUGH
        small_points[mine] = np.round((points[mine] - middle) * steps)
        small_uvs[mine] = np.round(uvs[mine] * fine)
        frames.append([*middle.tolist(), steps, fine])
    own = materials < len(scene.materials)
    used = np.unique(materials[own])  # the map paints every one that it is given, which takes memory
    materials = np.where(own, np.searchsorted(used, materials), len(used) + materials.astype(int) - len(scene.materials))
    order, kept = _shared_corners(small_points, small_uvs, materials, features, _facing(points, 4 if far_off else 100))
    model = {
        "origin": scene.origin,
        "mats": [paint(scene.place.library.materials[scene.materials[i]]) for i in used],
        "ids": scene.mesh.ids,
        "triangles": len(points),
        "corners": len(kept),
        "frames": frames,
    }
    if scene.mesh.normals:  # the map works out how a smooth surface faces, so it only needs to know which features have one
        model["rounded"] = sorted({scene.mesh.features[triangle] for triangle in scene.mesh.normals})
    columns = [*small_points.reshape(-1, 3)[kept].T, *small_uvs.reshape(-1, 2)[kept].T]
    return model, (order, [*columns, features[kept // 3], materials[kept // 3]])


def _write_model(folder, name, model, lists):
    order, columns = lists
    names, triangles = folder / f"{name}.json", folder / f"{name}.bin"
    names.write_text(json.dumps(model, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    triangles.write_bytes(_bytes_apart(order, "<u4") + b"".join(_steps(column) for column in columns))
    return [names, triangles]


def _facing(points, parts=100):
    """Which way each triangle faces, in hundredths, or in fewer `parts` to take those that are nearly in one plane together."""
    across = np.cross(points[:, 1] - points[:, 0], points[:, 2] - points[:, 0])
    return np.round(across / np.maximum(np.linalg.norm(across, axis=1, keepdims=True), 1e-12) * parts).astype("i1")


def _shared_corners(points, uvs, materials, features, facing):
    """Keep each corner once for all the triangles that are the same there. Where they face different ways, an edge is sharp,
    so its corners are kept for each side.

    Returns the corners of every triangle, in order, and which corner of which triangle each one kept is from. A corner is
    given as how many corners back it is from the next new one, so 0 is a new one.
    """
    each = np.empty(points.size // 3, [("where", "<i2", 4), ("how", "i1", 8)])
    each["where"][:, :3], each["where"][:, 3] = points.reshape(-1, 3), uvs.reshape(-1, 2)[:, 0]
    each["how"][:, :2] = uvs.reshape(-1, 2)[:, 1:].copy().view("i1")
    each["how"][:, 2:4] = np.repeat(features.astype("<u2"), 3)[:, None].view("i1")
    each["how"][:, 4] = np.repeat(materials, 3).astype("u1").view("i1")
    each["how"][:, 5:] = np.repeat(facing, 3, 0)
    same = np.zeros(len(each), int)
    for half in each.view("<u8").reshape(-1, 2).T:  # sorting whole numbers is many times faster than sorting rows
        _, part = np.unique(half, return_inverse=True)
        _, same = np.unique(same * (part.max(initial=0) + 1) + part, return_inverse=True)
    _, first = np.unique(same, return_index=True)
    kept = np.sort(first)
    number = np.empty(len(kept), int)
    number[np.argsort(first)] = np.arange(len(kept))
    new = np.zeros(len(each), int)
    new[kept] = 1
    return np.cumsum(new) - new - number[same], kept


def _steps(values):
    """How far each number is from the one before, with small steps either way as small numbers: 0, -1, 1, -2, 2."""
    step = np.diff(values.astype("<i2"), prepend=np.int16(0))  # it goes round from the largest to the smallest, and back
    return _bytes_apart((step << 1) ^ (step >> 15), "<u2")


def _bytes_apart(values, kind):
    """All the first bytes, then all the second. Most of the second are 0, so they take next to no space when squeezed."""
    return values.astype(kind).view("u1").reshape(-1, np.dtype(kind).itemsize).T.tobytes()
