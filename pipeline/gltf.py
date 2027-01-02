"""Reads hand-made models, and writes a place's buildings out, as binary glTF 2.0 (.glb).

glTF is in metres with x east, y up and z south. The pipeline has x east, y north and z up.
"""

import json
import struct

import numpy as np

from .movements import pose, quaternion, steps, zero
from .shapes import Problem

JSON_CHUNK, BINARY_CHUNK = 0x4E4F534A, 0x004E4942
COMPONENTS = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDTHS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
FLOAT, TRIANGLES, ARRAY_BUFFER = 5126, 4, 34962
PICTURES = {"image/jpeg": ".jpg", "image/png": ".png"}  # that a scan can have wrapped round it


# Reading


def open_glb(path):
    """The JSON part and the binary part of a .glb file."""
    data = path.read_bytes()
    if data[:4] != b"glTF" or len(data) < 20:
        raise Problem("isn't a binary glTF file. In Blender, choose File, Export, glTF 2.0, and the format glTF Binary")
    version, length = struct.unpack("<II", data[4:12])
    if version != 2 or length > len(data):
        raise Problem("is damaged or isn't glTF 2.0. Export it again")
    document, binary, at = None, b"", 12
    while at + 8 <= length:
        size, kind = struct.unpack("<II", data[at : at + 8])
        chunk = data[at + 8 : at + 8 + size]
        if kind == JSON_CHUNK:
            document = json.loads(chunk)
        elif kind == BINARY_CHUNK:
            binary = chunk
        at += 8 + size
    if document is None:
        raise Problem("has no contents. Export it again")
    return document, binary


def read_glb(path, materials, parts=(), wanted=None):
    """The triangles of a hand-made model as (corners, material, texture positions), ready for Mesh.face.

    Where the model is shaded smooth, there is a fourth thing: the way that the surface faces at each corner.

    `parts` are the names its objects can have, and `wanted` those to read, or None for them all.
    """
    document, binary = open_glb(path)
    if document.get("extensionsRequired"):
        raise Problem(f"needs {', '.join(document['extensionsRequired'])}. Export it again without compression")
    if document.get("images"):
        raise Problem(
            "has pictures in it. Remove them: materials take their look from models/shared/materials. "
            "If it is a scan with a photograph wrapped round it, name its source under 'scan' in the building file"
        )
    names = [m.get("name", "").split(".")[0] for m in document.get("materials", [])]  # Blender adds .001
    unknown = sorted({n or "(no name)" for n in names if n not in materials})
    if unknown:
        raise Problem(f"uses materials that aren't in data/models/shared/materials: {', '.join(unknown)}")
    found = []
    scene = document["scenes"][document.get("scene", 0)]
    for node in scene.get("nodes", []):
        _walk(document, binary, node, np.eye(4), names, materials, found, parts, None)
    if not found:
        raise Problem("has no triangles in it")
    if missing := [part for part in parts if part not in {part for part, _ in found}]:
        raise Problem(f"has no object called {missing[0]!r}, which the building file lists. Rename it in Blender")
    if parts and any(part is None for part, _ in found):
        raise Problem("has objects that aren't in a part. When the building file lists parts, name every object after one")
    return [face for part, face in found if wanted is None or part in wanted]


def read_scan(path):
    """A scan with one picture wrapped round it: the corners of its triangles, where each is in the picture, and the picture."""
    document, binary = open_glb(path)
    if odd := [name for name in document.get("extensionsRequired", [])]:
        raise Problem(f"needs {', '.join(odd)}. Export it again without compression")
    pictures = document.get("images", [])
    if len(pictures) != 1 or pictures[0].get("mimeType") not in PICTURES or "bufferView" not in pictures[0]:
        raise Problem("needs one picture inside it, as JPEG or PNG. A scan with several needs them put together first")
    found = []
    scene = document["scenes"][document.get("scene", 0)]
    for node in scene.get("nodes", []):
        _walk_scan(document, binary, node, np.eye(4), found)
    if not found:
        raise Problem("has no triangles in it")
    view = document["bufferViews"][pictures[0]["bufferView"]]
    start = view.get("byteOffset", 0)
    picture = binary[start : start + view["byteLength"]]
    return np.concatenate([p for p, _ in found]), np.concatenate([uv for _, uv in found]), picture


def _walk_scan(document, binary, index, above, found):
    node = document["nodes"][index]
    matrix = above @ _matrix(node)
    for primitive in document["meshes"][node["mesh"]]["primitives"] if "mesh" in node else []:
        if primitive.get("mode", TRIANGLES) != TRIANGLES or "TEXCOORD_0" not in primitive["attributes"]:
            raise Problem("has something in it that the picture isn't wrapped round. Leave only faces that have the picture")
        points = _accessor(document, binary, primitive["attributes"]["POSITION"]).astype(float)
        points = np.c_[points, np.ones(len(points))] @ matrix.T
        points = np.c_[points[:, 0], -points[:, 2], points[:, 1]]
        uv = _accessor(document, binary, primitive["attributes"]["TEXCOORD_0"]).astype(float) * [1, -1] + [0, 1]
        order = np.arange(len(points))
        if "indices" in primitive:
            order = _accessor(document, binary, primitive["indices"]).ravel().astype(int)
        order = order.reshape(-1, 3)
        found.append((points[order], uv[order]))
    for child in node.get("children", []):
        _walk_scan(document, binary, child, matrix, found)


def _walk(document, binary, index, above, names, materials, found, parts, part):
    node = document["nodes"][index]
    name = node.get("name", "").split(".")[0]
    part = part or (name if name in parts else None)
    matrix = above @ _matrix(node)
    for primitive in document["meshes"][node["mesh"]]["primitives"] if "mesh" in node else []:
        if primitive.get("mode", TRIANGLES) != TRIANGLES:
            raise Problem("has loose edges or points in it. Leave only faces")
        if "material" not in primitive:
            raise Problem("has faces with no material. Give each face a material from models/shared/materials")
        name = names[primitive["material"]]
        points = _accessor(document, binary, primitive["attributes"]["POSITION"]).astype(float)
        points = np.c_[points, np.ones(len(points))] @ matrix.T
        points = np.c_[points[:, 0], -points[:, 2], points[:, 1]]
        order = np.arange(len(points))
        if "indices" in primitive:
            order = _accessor(document, binary, primitive["indices"]).ravel().astype(int)
        if np.linalg.det(matrix[:3, :3]) < 0:  # mirrored in Blender, so inside out
            order = order.reshape(-1, 3)[:, ::-1].ravel()
        uv = None
        if "metres_per_repeat" not in materials[name].get("extras", {}):  # stretched once, so it needs its own positions
            if "TEXCOORD_0" in primitive["attributes"]:
                uv = _accessor(document, binary, primitive["attributes"]["TEXCOORD_0"]).astype(float) * [1, -1] + [0, 1]
        normals = None
        if "NORMAL" in primitive["attributes"]:
            normals = _accessor(document, binary, primitive["attributes"]["NORMAL"]).astype(float) @ np.linalg.inv(matrix[:3, :3])
            normals = np.c_[normals[:, 0], -normals[:, 2], normals[:, 1]]
            normals /= np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-12)
        for triangle in order.reshape(-1, 3):
            face = points[triangle], name, None if uv is None else uv[triangle]
            curved = normals is not None and _curved(normals[triangle])
            found.append((part, (*face, normals[triangle]) if curved else face))
    for child in node.get("children", []):
        _walk(document, binary, child, matrix, names, materials, found, parts, part)


def _curved(normals):
    """Whether the corners of a triangle face different ways, as on a rounded shape."""
    return np.abs(normals - normals[0]).max() > 1e-3


def _matrix(node):
    if "matrix" in node:
        return np.array(node["matrix"], float).reshape(4, 4).T
    x, y, z, w = node.get("rotation", (0, 0, 0, 1))
    turn = np.array(
        [
            [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
            [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
            [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)],
        ]
    )
    matrix = np.eye(4)
    matrix[:3, :3] = turn * node.get("scale", (1, 1, 1))
    matrix[:3, 3] = node.get("translation", (0, 0, 0))
    return matrix


def _accessor(document, binary, index):
    accessor = document["accessors"][index]
    view = document["bufferViews"][accessor["bufferView"]]
    kind, width = np.dtype(COMPONENTS[accessor["componentType"]]), WIDTHS[accessor["type"]]
    start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    stride = view.get("byteStride", kind.itemsize * width)
    values = np.ndarray((accessor["count"], width), kind, binary, start, (stride, kind.itemsize))
    if accessor.get("normalized"):
        values = values / np.iinfo(kind).max
    return values


# Writing


def kind_of(picture):
    """Whether the bytes of a picture are a JPEG or a PNG."""
    return "image/png" if picture[:4] == b"\x89PNG" else "image/jpeg"


def write_glb(path, scene, names, extras=None, notice=""):
    """Write the named features of a scene. `extras` maps a name to facts stored on its node.

    The zero point of a clock's hand is the middle of its dial, so that it can be turned. That of a part that moves is what it
    turns about, and each movement is an animation.
    """
    moves = {move["feature"]: move for movement in scene.mesh.movements for move in movement["moves"]}
    hands = {clock[hand]: (hand, clock) for clock in scene.mesh.clocks for hand in ("hour", "minute")}
    points, uvs, materials, _ = scene.mesh.arrays()
    curves = scene.mesh.normals
    binary, views, accessors, meshes, nodes = bytearray(), [], [], [], []

    def add(values, bounds=False, corners=True):
        values = np.ascontiguousarray(values, "<f4")
        views.append({"buffer": 0, "byteOffset": len(binary), "byteLength": values.nbytes})
        if corners:
            views[-1]["target"] = ARRAY_BUFFER
        binary.extend(values.tobytes())
        kind = {1: "SCALAR", 2: "VEC2", 3: "VEC3", 4: "VEC4"}[values.shape[1]]
        accessor = {"bufferView": len(views) - 1, "componentType": FLOAT, "count": len(values), "type": kind}
        if bounds:
            accessor.update(min=values.min(0).tolist(), max=values.max(0).tolist())
        accessors.append(accessor)
        return len(accessors) - 1

    triangles = {}
    for name, found in zip(scene.mesh.ids, scene.mesh.by_feature()):
        triangles.setdefault(name, []).append(found)
    for name in names:
        mine = np.sort(np.concatenate(triangles[name]))
        if not len(mine):
            continue
        corners = points[mine]
        flat = corners.reshape(-1, 3)
        middle = np.r_[(flat[:, :2].min(0) + flat[:, :2].max(0)) / 2, flat[:, 2].min()].round(2)
        about = extras.get(name) if extras else None
        if name in hands:
            hand, clock = hands[name]
            middle, (east, north) = np.array(clock["at"]).round(2), clock["three"]
            about = {"clock": {"hand": hand, "shows": clock["shows"], "axis": [north, 0, east]}}  # out of the dial
        elif name in moves and (at := zero(moves[name])) is not None:
            middle = at.round(2)
        primitives = []
        for material in np.unique(materials[mine]):
            same = materials[mine] == material
            shape = (corners[same] - middle)[:, :, [0, 2, 1]] * [1, 1, -1]
            normal = np.cross(shape[:, 1] - shape[:, 0], shape[:, 2] - shape[:, 0])
            size = np.linalg.norm(normal, axis=1, keepdims=True)
            normal = np.where(size > 1e-12, normal / np.maximum(size, 1e-12), [0, 1, 0])
            normal = np.repeat(normal, 3, 0).reshape(-1, 3, 3)
            for i, triangle in enumerate(mine[same]):
                if triangle in curves:
                    normal[i] = curves[triangle][:, [0, 2, 1]] * [1, 1, -1]
            attributes = {
                "POSITION": add(shape.reshape(-1, 3), True),
                "NORMAL": add(normal.reshape(-1, 3)),
                "TEXCOORD_0": add(uvs[mine][same].reshape(-1, 2) * [1, -1] + [0, 1]),
            }
            primitives.append({"attributes": attributes, "material": int(material)})
        meshes.append({"name": name, "primitives": primitives})
        node = {"name": name, "mesh": len(meshes) - 1, "translation": [middle[0], middle[2], -middle[1]]}
        nodes.append({**node, "extras": about} if about else node)

    animations = [_animation(movement, nodes, add) for movement in scene.mesh.movements]
    looks, wrapped = [scene.place.library.materials[name] for name in scene.materials], {}
    drawn = np.concatenate([found for name in names for found in triangles[name]] or [np.array([], int)])
    if (materials[drawn] >= len(looks)).any():  # a file with none of the scans doesn't carry their photographs
        images = []
        for picture in scene.mesh.pictures:
            binary.extend(b"\0" * (-len(binary) % 4))
            views.append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(picture)})
            binary.extend(picture)
            images.append({"bufferView": len(views) - 1, "mimeType": kind_of(picture)})
            look = {"baseColorTexture": {"index": len(images) - 1}, "metallicFactor": 0, "roughnessFactor": 1}
            looks.append({"name": "scan", "doubleSided": True, "pbrMetallicRoughness": look})
        wrapped = {"images": images, "textures": [{"source": i} for i in range(len(images))]}

    asset = {"version": "2.0", "generator": "OpenHeritage"}
    asset["extras"] = {"crs": scene.place.settings["crs"], "origin": scene.origin}
    if notice:
        asset["copyright"] = notice
    document = {
        "asset": asset,
        "scene": 0,
        "scenes": [{"nodes": list(range(len(nodes)))}],
        "nodes": nodes,
        "meshes": meshes,
        "materials": looks,
        **wrapped,
        **({"animations": animations} if (animations := [each for each in animations if each]) else {}),
        "accessors": accessors,
        "bufferViews": views,
        "buffers": [{"byteLength": len(binary)}],
    }
    text = json.dumps(document, ensure_ascii=False, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    binary.extend(b"\0" * (-len(binary) % 4))
    with open(path, "wb") as file:
        file.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(binary)))
        file.write(struct.pack("<II", len(text), JSON_CHUNK) + text)
        file.write(struct.pack("<II", len(binary), BINARY_CHUNK) + bytes(binary))


def _animation(movement, nodes, add):
    """A movement from rest to its other end, for programs that play them, or None if its parts aren't among the nodes."""
    upright = lambda points: np.asarray(points)[..., [0, 2, 1]] * [1, 1, -1]
    numbers, samplers, channels = {node["name"]: i for i, node in enumerate(nodes)}, [], []
    for move in movement["moves"]:
        if (number := numbers.get(move["feature"])) is None:
            continue
        x, up, south = nodes[number]["translation"]
        done, rest = steps(move), np.array([x, -south, up])
        times = add(done[:, None] * movement["seconds"], True, False)
        poses = [pose(move, share) for share in done]
        values = {"translation": upright([turn @ rest + shift for turn, shift in poses])}
        if "turn" in move:
            axis, degrees = upright(move["turn"]["axis"]), move.get("itself", move["turn"])["degrees"]
            values["rotation"] = np.array([quaternion(axis, degrees * share) for share in done])
        for path, each in values.items():
            samplers.append({"input": times, "output": add(each, False, False), "interpolation": "LINEAR"})
            channels.append({"sampler": len(samplers) - 1, "target": {"node": number, "path": path}})
    about = {key: movement[key] for key in ("button", "back", "kind", "real_seconds") if key in movement}
    name = f"{movement['building']}/{movement['id']}"
    return {"name": name, "samplers": samplers, "channels": channels, "extras": about} if channels else None
