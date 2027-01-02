"""The simpler copy of a place, for the maps of places close by."""

import json
import subprocess

import numpy as np

from pipeline.build import write_near_model
from pipeline.nearby import CELL, simpler
from pipeline.place import PLACES, ROOT, Place
from pipeline.scene import Scene

PAGE = {"name": "A place", "extent": [0, 0, 9, 9], "frame": {"origin": [0, 0]}, "view": {"zoom": 17}}


def block(x, y, z, size):
    """The twelve triangles of a cube."""
    corners = np.array([[i & 1, i >> 1 & 1, i >> 2] for i in range(8)]) * size + [x, y, z]
    sides = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    return [corners[list(three)] for a, b, c, d in sides for three in ((a, b, c), (a, c, d))]


def less(*blocks):
    points = np.array([triangle for each in blocks for triangle in each], float)
    features = np.repeat(np.arange(len(blocks)), 12)
    return simpler(points, points[:, :, :2], np.zeros(len(points), int), features)


def test_what_is_large_stays_as_it_was():
    wall = block(10, 20, 0, 8)
    points, _, _, features = less(wall)
    assert np.allclose(points, wall) and features.tolist() == [0] * 12


def test_what_nobody_could_see_goes():
    points, _, _, features = less(block(0, 0, 0, 8), block(20, 0, 0, CELL / 2), block(30, 0, 0, CELL * 1.5))
    assert set(features.tolist()) == {0} and len(points) == 12


def test_nothing_moves_far():
    rng = np.random.default_rng(1)
    points = np.cumsum(rng.normal(0, 1, (400, 3, 3)), axis=1) + 50
    given = points.reshape(-1, 3)
    made = simpler(points, points[:, :, :2], np.zeros(400, int), np.zeros(400, int))[0].reshape(-1, 3)
    assert max(np.linalg.norm(given - one, axis=1).min() for one in made) <= CELL * 3**0.5


def test_a_place_with_nothing_built_has_an_empty_one(tmp_path):
    write_near_model(tmp_path, Scene(Place(PLACES / "clumber-park")), PAGE)
    assert json.loads((tmp_path / "near-model.json").read_text())["triangles"] == 0


# What mesh.js makes of it on the map of another place, whose middle is 500 metres east and 200 north of its own
READS = """
import { readFileSync } from 'node:fs';
const [, js, names, triangles] = process.argv;
const { setFrame } = await import(`${js}/flat.js`);
const { mesh } = await import(`${js}/mesh.js`);
const frame = { fu: [1, 0, 0, 0, 0], fv: [0, 1, 0, 0, 0], mx: 0.5, my: 0.3, scale: 1e-8 };
setFrame(frame);
const J = JSON.parse(readFileSync(names, 'utf8'));
const open = { ...frame, mx: 0.5 + 500e-8, my: 0.3 - 200e-8 };
const { box } = mesh(J, new Uint8Array(readFileSync(triangles)).buffer, J.mats.map(() => [1, 1]), open);
console.log(JSON.stringify(Object.fromEntries(J.ids.map((id, i) => [id, box[i]]))));
"""


def test_it_has_what_stands_there_today_and_goes_where_it_belongs(tmp_path):
    scene = Scene(Place(PLACES / "clumber-park"))
    for name in ("tower", "former-hall", "inside-tower"):
        scene.mesh.feature(name)
        scene.mesh.frame(*scene.origin, 0, 0)
        scene.mesh.box(0, 0, 20, 30, 0, 40, "ashlar")
    scene.info["tower"] = {"name": "Tower", "osm": "w1;w2"}
    names, triangles = write_near_model(tmp_path, scene, PAGE)
    model = json.loads(names.read_text(encoding="utf-8"))
    assert model["triangles"] == 10 and model["osm"] == {"tower": "w1;w2"} and model["name"] == "A place"
    run = subprocess.run(
        ["node", "--input-type=module", "-e", READS, (ROOT / "site/public/js").as_uri(), names, triangles],
        capture_output=True,
        text=True,
        timeout=60,
    )
    assert run.returncode == 0, run.stderr
    west, south, low, east, north, high = json.loads(run.stdout)["tower"]
    middle = [(west + east) / 2, (south + north) / 2]
    assert np.allclose(middle, [-490, -185], atol=0.1) and np.allclose([low, high], [0, 40], atol=0.1)
