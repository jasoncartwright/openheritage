"""Plants that come in several colours."""

import json
import subprocess
from pathlib import Path


def test_plants_with_several_colours_are_shared_out_between_them():
    ran = subprocess.run(["node", Path(__file__).with_name("flowers.mjs")], capture_output=True, text=True, timeout=60, check=False)
    assert ran.returncode == 0, ran.stderr
    found = json.loads(ran.stdout)
    assert found["looks"] == ["white", "pink"]  # the first colour is the kind's own, so it needs no look
    assert set(found["oaks"]) == {0}, "a plant with no flowers stays as it was"
    counts = [found["magnolias"].count(look) for look in (0, 7, 8)]
    assert sum(counts) == len(found["magnolias"]) and min(counts) > 60
    assert found["again"] == found["magnolias"]  # the same one has the same colour every time
