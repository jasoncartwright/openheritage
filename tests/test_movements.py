"""Parts of a building that a button moves: how they are drawn, checked and written down, and how the map moves them."""

import json
import os
import subprocess
from copy import deepcopy

import numpy as np
import pytest

from pipeline import schema
from pipeline.build import write_map_model
from pipeline.check import Report, check_movements
from pipeline.gltf import write_glb
from pipeline.movements import pose
from pipeline.place import PLACES, ROOT, Building, Place
from pipeline.scene import Scene

SHAPE = """use <openheritage-1.scad>
part("posts") material("ashlar") box([-1, 3, 0], [1, 4, 12]);
part("arms") material("iron") box([-0.5, -2, 2], [0.5, 2, 18]);
part("gondola") material("iron") box([-2, -1.5, 15], [2, 1.5, 17]);
part("gate") material("timber") box([5, 0, 0], [6, 1, 4]);
"""
TURN = {"at": [0, 0, 10], "axis": [0, 1, 0], "degrees": 180}
ROTATE = {
    "id": "rotate",
    "button": "Rotate the wheel",
    "kind": "onwards",
    "seconds": 10,
    "real_seconds": 240,
    "moves": [{"part": "arms", "turn": TURN}, {"part": "gondola", "turn": TURN, "itself": {"at": [0, 0, 16], "degrees": 0}}],
}
LIFT = {
    "id": "lift",
    "button": "Raise the gate",
    "back": "Lower the gate",
    "kind": "there-and-back",
    "seconds": 4,
    "moves": [{"part": "gate", "slide": [0, 0, 3]}],
}


def wheel(folder, *movements, former=False):
    """A wheel with a gondola, and a gate beside it, on a model that is turned on its ground."""
    (folder / "wheel.scad").write_text(SHAPE)
    parts = [{"id": name, "name": name} for name in ("posts", "arms", "gondola", "gate")]
    feature = {
        "geometry": {"type": "Point", "coordinates": [-1.0628, 53.2639]},
        "properties": {"name": "Wheel", "ele": 30, "how": "", "evidence": {"movement": {"basis": "guess"}}},
        "model": {"file": "wheel.scad", "turn": 30, "parts": parts, "movements": deepcopy([*movements])},
    }
    return Building(folder / "wheel.geojson", feature, former)


@pytest.fixture(scope="module")
def scene(tmp_path_factory):
    scene = Scene(Place(PLACES / "clumber-park"))
    scene.building(wheel(tmp_path_factory.mktemp("wheel"), ROTATE, LIFT))
    return scene


def points(scene, name):
    return scene.mesh.arrays()[0][scene.mesh.by_feature()[scene.mesh.ids.index(name)]].reshape(-1, 3)


def moved(scene, name, share):
    move = next(move for movement in scene.mesh.movements for move in movement["moves"] if move["feature"] == name)
    turn, shift = pose(move, share)
    return points(scene, name) @ turn.T + shift


def space(points):
    return np.r_[points.min(0), points.max(0)]


def test_each_part_that_moves_is_drawn_by_itself(scene):
    assert scene.mesh.ids == ["wheel", "wheel/arms", "wheel/gondola", "wheel/gate"]
    assert scene.triangles("wheel") == scene.triangles("wheel/gate") == 12  # and only the posts are left in the first


def test_a_gondola_is_carried_round_and_stays_level(scene):
    rest = points(scene, "wheel/gondola")
    assert moved(scene, "wheel/gondola", 1) == pytest.approx(rest - [0, 0, 12], abs=0.01)
    half = moved(scene, "wheel/gondola", 0.5) - rest
    assert half == pytest.approx(np.tile(half[0], (len(half), 1)), abs=0.001)  # all of it has gone the same way
    assert half[0][2] == pytest.approx(-6, abs=0.01) and np.hypot(*half[0][:2]) == pytest.approx(6, abs=0.01)


def test_a_turn_goes_the_same_way_as_in_openscad(scene):
    # rotate([0, 90, 0]) takes up to x, and the model is turned by 30 degrees from there
    top = moved(scene, "wheel/arms", 0.5)
    middle = pose({"turn": scene.mesh.movements[0]["moves"][0]["turn"]}, 0)[1] + scene.mesh.movements[0]["moves"][0]["turn"]["at"]
    along = (top - middle) @ [np.cos(np.pi / 6), np.sin(np.pi / 6), 0]
    assert (along.min(), along.max()) == pytest.approx((-8, 8), abs=0.01)
    assert top[:, 2].max() - middle[2] == pytest.approx(0.5, abs=0.01)
    assert moved(scene, "wheel/gate", 1) == pytest.approx(points(scene, "wheel/gate") + [0, 0, 3], abs=0.001)


def test_the_download_has_each_movement_as_an_animation(scene, tmp_path):
    write_glb(tmp_path / "wheel.glb", scene, scene.mesh.ids)
    data = (tmp_path / "wheel.glb").read_bytes()
    size = int.from_bytes(data[12:16], "little")
    document, binary = json.loads(data[20 : 20 + size]), data[28 + size :]
    names = [animation["name"] for animation in document["animations"]]
    assert names == ["wheel/rotate", "wheel/lift"]
    assert document["animations"][0]["extras"] == {"button": "Rotate the wheel", "kind": "onwards", "real_seconds": 240}

    def read(number):
        accessor = document["accessors"][number]
        start = document["bufferViews"][accessor["bufferView"]]["byteOffset"]
        wide = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[accessor["type"]]
        return np.frombuffer(binary, "<f4", accessor["count"] * wide, start).reshape(-1, wide)

    for animation, seconds in zip(document["animations"], (10, 4), strict=True):
        for channel in animation["channels"]:
            sampler = animation["samplers"][channel["sampler"]]
            times, values = read(sampler["input"]), read(sampler["output"])
            node = document["nodes"][channel["target"]["node"]]
            assert (times[0], times[-1]) == (0, seconds) and len(times) == len(values)
            if channel["target"]["path"] == "rotation":
                assert values[0] == pytest.approx([0, 0, 0, 1])
                level = node["name"] == "wheel/gondola"
                assert values[-1] == pytest.approx([0, 0, 0, 1] if level else [-0.5, 0, -(0.75**0.5), 0], abs=0.001)
            else:
                assert values[0] == pytest.approx(node["translation"], abs=0.001)
                change = values[-1] - values[0]
                down = {"wheel/arms": 0, "wheel/gondola": -12, "wheel/gate": 3}[node["name"]]
                assert change == pytest.approx([0, down, 0], abs=0.01)


# Moves everything by some shares, one after the other, and says what space each part then takes
MOVES = """
import { readFileSync } from 'node:fs';
const [, js, folder] = process.argv;
const { setFrame } = await import(`${js}/flat.js`);
const { mesh } = await import(`${js}/mesh.js`);
const { movementsOf } = await import(`${js}/movements.js`);
setFrame({ fu: [1, 0, 0, 0, 0], fv: [0, 1, 0, 0, 0] });
const J = JSON.parse(readFileSync(`${folder}/map-model.json`, 'utf8'));
const { pos, look, feature, box } = mesh(J, new Uint8Array(readFileSync(`${folder}/map-model.bin`)).buffer, J.mats.map(() => [1, 1]));
const list = (array) => ({ array, addUpdateRange() {} });
const before = [...look];
let back = 0; // how far a corner is from where it was at rest, once it is taken back
const rest = pos.slice();
const all = movementsOf(J, list(pos), list(look), feature, box, (f, m, t) => {
  feature.forEach((g, i) => {
    if (g !== f) return;
    const p = [0, 1, 2].map((k) => pos[i * 3 + k] - t[k]);
    for (let k = 0; k < 3; k++) back = Math.max(back, Math.abs(m[k] * p[0] + m[k + 3] * p[1] + m[k + 6] * p[2] - rest[i * 3 + k]));
  });
});
const found = [0.5, 1, 0].map((share) => {
  for (const movement of all) movement.to(share);
  return structuredClone(box);
});
const turned = Math.max(...before.map((v, i) => Math.abs(v - look[i])));
console.log(JSON.stringify({ found, turned, back, space: all[0].space() }));
"""


def test_the_map_moves_them_to_the_same_places(scene, tmp_path):
    write_map_model(tmp_path, scene)
    said = node(MOVES, tmp_path)
    for share, boxes in zip((0.5, 1, 0), said["found"], strict=True):
        assert boxes[0] == pytest.approx(space(points(scene, "wheel")), abs=0.01)
        for name, box in zip(scene.mesh.ids[1:], boxes[1:], strict=True):
            assert box == pytest.approx(space(moved(scene, name, share)), abs=0.01)
    assert said["turned"] <= 1  # it faces as it did, once it is back
    assert said["back"] < 0.001
    assert said["space"] == pytest.approx(space(np.concatenate([points(scene, name) for name in scene.mesh.ids])), abs=0.01)


# Presses a button, with the frames of a browser that draws 20 a second
PRESSES = """
const [, js] = process.argv;
const { control, eased, pace } = await import(`${js}/movements.js`);
let queue = [], now = 0, still = false;
globalThis.requestAnimationFrame = (f) => queue.push(f);
globalThis.cancelAnimationFrame = () => (queue = []);
const frames = (n) => { for (; n && queue.length; n--) { now += 50; const [f] = queue.splice(0); f(now); } };
const said = {};
for (const kind of ['there-and-back', 'onwards']) {
  let at = 0;
  const log = (said[kind] = []),
    it = control({ kind, seconds: 2, button: 'Go', back: 'Back', to: (s) => (at = s) }, { draw() {}, changed() {}, jumps: () => still }),
    note = () => log.push([it.words, +at.toFixed(3), queue.length]);
  note();
  it.press(); frames(21); note(); // half way
  it.press(); note(); // stopped
  it.press(); frames(99); note(); // at the other end
  it.press(); frames(99); note(); // and back, or on
  still = true; it.press(); note(); still = false;
}
said.eased = [0, 0.1, 0.5, 0.9, 1].map(eased);
said.pace = [[10, 240], [11, 45], [10, 10], [10, undefined]].map(([seconds, real_seconds]) => pace({ seconds, real_seconds }));
console.log(JSON.stringify(said));
"""


def test_what_the_button_does():
    said = node(PRESSES)
    bridge, turning = [["Go", 0, 0], ["Stop", 0.5, 1], ["Carry on", 0.5, 0]], ["Go", 1, 0]
    assert said["there-and-back"] == [*bridge, ["Back", 1, 0], ["Go", 0, 0], ["Back", 1, 0]]
    assert said["onwards"] == [*bridge, turning, ["Go", 2, 0], ["Go", 3, 0]]
    low, early, middle, late, high = said["eased"]
    assert (low, middle, high) == pytest.approx((0, 0.5, 1)) and early == pytest.approx(1 - late) and early < 0.1
    assert said["pace"] == ["About 25 times as fast as in life", "About 4 times as fast as in life", "", ""]


def node(code, *given):
    command = ["node", "--input-type=module", "-e", code, (ROOT / "site/public/js").as_uri(), *map(str, given)]
    run = subprocess.run(command, capture_output=True, text=True, timeout=60, check=False, env={**os.environ})
    assert run.returncode == 0, run.stderr
    return json.loads(run.stdout)


@pytest.mark.parametrize(
    ("change", "says"),
    [
        (lambda b: None, None),
        (lambda b: b.model["movements"][0]["moves"][0].update(part="arm"), "isn't among the parts"),
        (lambda b: b.model["parts"][1].update(where="inside"), "which the map doesn't show"),
        (lambda b: b.model["parts"][1].update(end_date="1950"), "which the map doesn't show"),
        (lambda b: b.model["movements"][1]["moves"][0].update(part="arms"), "is moved twice"),
        (lambda b: b.model["movements"][0]["moves"][0].update(turn={**TURN, "axis": [0, 0, 0]}), "has no length"),
        (lambda b: b.model["movements"][1].update(id="rotate"), "two movements have the id"),
        (lambda b: b.model["movements"][0].update(back="Turn it back"), "no way back"),
        (lambda b: b.tags["evidence"].clear(), "how 'movement' is known"),
        (lambda b: setattr(b, "former", True), "is no longer there"),
    ],
)
def test_what_moves_is_checked(tmp_path, change, says):
    building, report = wheel(tmp_path, ROTATE, LIFT), Report()
    change(building)
    check_movements(building, report)
    told = str(report.problems)
    assert says in told if says else not report.problems


@pytest.mark.parametrize(
    ("wrong", "fine"),
    [
        ({}, True),
        ({"kind": "there-and-back"}, False),  # with no words for the way back
        ({"moves": [{"part": "arms"}]}, False),
        ({"moves": [{"part": "arms", "turn": TURN, "slide": [0, 0, 1]}]}, False),
        ({"moves": [{"part": "arms", "slide": [0, 0, 1], "itself": {"at": [0, 0, 0], "degrees": 0}}]}, False),
    ],
)
def test_the_schema_of_a_movement(wrong, fine):
    model = {"file": "wheel.scad", "parts": [{"id": "arms", "name": "Arms"}], "movements": [{**ROTATE, **wrong}]}
    assert bool(schema.problems(model, "model")) != fine
