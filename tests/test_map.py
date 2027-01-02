"""What the map is given: dates in words, and a page that agrees with the place's own files."""

import json
import subprocess
import threading
import urllib.error
import urllib.request
import zipfile

import numpy as np
import pytest
from jsonschema import Draft202012Validator

from pipeline import camera, serve
from pipeline.dates import in_words, when
from pipeline.geo import BRITISH, IRISH
from pipeline.page import EARTH, _mercator, _terms, frame
from pipeline.place import PLACES, ROOT, Place
from pipeline.schema import SCHEMAS
from pipeline.shapes import Problem


@pytest.mark.parametrize(
    "date, words",
    [
        ("1889", "1889"),
        ("1765~", "About 1765"),
        ("1886/1889", "1886 to 1889"),
        ("186X~", "About the 1860s"),
        ("17XX", "18th century"),
        ("17XX/18XX", "18th to 19th century"),
        ("1774/..", "From 1774"),
        ("[1879..]", "1879 or later"),
        ("[..1879]", "1879 or earlier"),
        ("1938-03-02", "2 March 1938"),
        ("[1100..1150]", "Between 1100 and 1150"),
        ("../1538", "Until 1538"),
        ("0122~", "About AD 122"),
        ("01XX", "2nd century"),
        ("-0054", "55 BC"),
        ("-2500~", "About 2500 BC"),
        ("-3000~/-2000~", "About 3000 to about 2000 BC"),
        ("-02XX/01XX", "3rd century BC to 2nd century"),
        ("-03XX/-01XX", "4th to 2nd century BC"),
        ("-2XXX", "3rd millennium BC"),
        ("1XXX", "2nd millennium"),
    ],
)
def test_dates_read_as_words(date, words):
    assert in_words(date) == words
    assert _date_problems(date) == []


def test_something_that_ended_on_a_known_day_says_on():
    assert [when(date) for date in ("1938", "2025-10", "2025-10-22")] == ["in 1938", "in October 2025", "on 22 October 2025"]


@pytest.mark.parametrize("date", ["1889ish", "122", "2500 BC", "XXXX", "..1879", "[1879]", "18XX-", "-54"])
def test_dates_in_other_forms_are_refused(date):
    assert _date_problems(date)


def _date_problems(date):
    rule = json.loads((SCHEMAS / "common.schema.json").read_text())["$defs"]["date"]
    return list(Draft202012Validator(rule).iter_errors(date))


@pytest.mark.parametrize("grid, origin", [(BRITISH, [462500, 374500]), (IRISH, [694700, 944500])])
def test_frame_puts_the_grid_on_the_web_map(grid, origin):
    extent = [origin[0] - 2500, origin[1] - 2500, origin[0] + 2500, origin[1] + 2500]
    made = frame(grid, origin, extent)
    points = np.array([extent[:2], origin, [origin[0] + 1821, origin[1] + 2043]], float)
    x, y = _mercator(np.array(grid.to_lonlat(points))).T
    flat = np.stack([(x - made["mx"]) / made["scale"], (made["my"] - y) / made["scale"]], -1)
    guess = _terms(points - origin) @ np.array([made["fu"], made["fv"]]).T
    assert np.abs(guess - flat).max() < 0.01  # metres
    assert made["scale"] == pytest.approx(1 / (EARTH * np.cos(np.radians(grid.to_lonlat(origin)[1]))))


@pytest.fixture
def folders(tmp_path, monkeypatch):
    """A site and a build of our own, with nothing built."""
    monkeypatch.setattr(serve, "BUILD", tmp_path / "build")
    monkeypatch.setattr(serve, "SITE", tmp_path / "site/public")
    monkeypatch.setattr(serve, "build", lambda slug: None)
    monkeypatch.setattr(serve, "write_walks", lambda folder, place: None)
    (tmp_path / "site/public").mkdir(parents=True)
    (tmp_path / "site/public/index.html").write_text("the map")
    (tmp_path / "secret").write_text("no")
    return tmp_path


def pack(path, *names):
    with zipfile.ZipFile(path, "w") as file:
        for name in names:
            file.writestr(name, json.dumps({}) if name.endswith("thumbs.json") else json.dumps(name))
    return path


def not_there(address):
    raise urllib.error.HTTPError(address, 404, "Not Found", {}, None)


def test_map_says_what_is_missing(folders, monkeypatch):
    monkeypatch.setattr(camera, "from_the_web", not_there)
    with pytest.raises(Problem, match="no landscape or photos folder.*--landscape"):
        serve.server("a-place", 0)


def test_map_borrows_what_the_public_map_has(folders, monkeypatch, capsys):
    """Somebody who changes one building needn't make the ground first."""
    online = {
        "/place/a-place/latest.json": json.dumps(
            {"landscape": "landscape", "photo": "photo", "made": {"landscape": {"from": "old"}}}
        ),
        "/place/a-place/landscape/plants.json": "the plants",
        "/place/a-place/photo/thumbs.json": "the photographs",
    }

    def from_the_web(address):
        path = address.removeprefix(camera.FILES)
        return (online[path].encode(), "application/json") if path in online else not_there(address)

    monkeypatch.setattr(camera, "from_the_web", from_the_web)
    monkeypatch.setattr(serve.changed, "landscape", lambda slug: "new")
    serving = serve.server("a-place", 0)
    said = capsys.readouterr().out
    assert "from the public map" in said and "a garden" in said and "landscape a-place --no-photos" in said
    threading.Thread(target=serving.serve_forever, daemon=True).start()
    home = f"http://127.0.0.1:{serving.server_port}/place/a-place"
    try:
        assert urllib.request.urlopen(f"{home}/landscape/plants.json").read() == b"the plants"
        assert urllib.request.urlopen(f"{home}/photos/thumbs.json?v=1").read() == b"the photographs"
        for path in ("landscape/nothing.json", "nothing.json", "landscape/../../secret"):
            with pytest.raises(urllib.error.HTTPError, match="404"):
                urllib.request.urlopen(f"{home}/{path}")
        assert not (folders / "build/a-place/landscape").exists()  # or the next time would think that it was made here
    finally:
        serving.shutdown()
        serving.server_close()


def test_landscape_holds_nothing_else(folders):
    with pytest.raises(Problem, match="has map-model.json in it"):
        serve.server("a-place", 0, pack(folders / "a.zip", "landscape/plants.json", "map-model.json"))


def test_map_serves_the_site_and_the_place(folders):
    serving = serve.server("a-place", 0, pack(folders / "a.zip", "landscape/plants.json", "photos/thumbs.json"))
    built = {"latest.json": "{}", "thing/chapel.json": "the chapel", "landscape/walk/the-lake.json": "the walk"}
    for name, words in built.items():  # what the real build leaves
        path = folders / "build/a-place" / name
        path.parent.mkdir(exist_ok=True)
        path.write_text(words)
    threading.Thread(target=serving.serve_forever, daemon=True).start()
    home = f"http://127.0.0.1:{serving.server_port}"

    def read(path):
        answer = urllib.request.urlopen(home + path)
        assert answer.url == home + path  # sent somewhere else, the page would show something else
        return answer.read().decode()

    try:
        assert read("/place/a-place") == "the map"
        assert read("/place/a-place/chapel") == "the map"
        assert read("/place/a-place/walk/the-lake") == "the map"
        assert read("/place/a-place/chapel.json") == "the chapel"
        assert read("/place/a-place/walk/the-lake.json") == "the walk"
        with pytest.raises(urllib.error.HTTPError):
            read("/a-place")
        assert read("/place/a-place/landscape/plants.json") == '"landscape/plants.json"'
        with pytest.raises(urllib.error.HTTPError):
            read("/place/%2e%2e/%2e%2e/secret")
        with pytest.raises(urllib.error.HTTPError):
            read("/place/no-place")
    finally:
        serving.shutdown()
        serving.server_close()


def test_photographs_with_old_names_get_their_new_ones(tmp_path):
    place = Place(PLACES / "clumber-park")
    new = next(iter(place.photos))
    old = new.partition("-")[2]
    for name in (f"{old}.webp", "another.webp"):
        (tmp_path / name).write_text("a photo")
    (tmp_path / "thumbs.json").write_text(json.dumps({old: "small"}))
    for _ in range(2):  # doing it again changes nothing
        serve.name_photos(tmp_path, place)
    assert {path.name for path in tmp_path.glob("*.webp")} == {f"{new}.webp", "another.webp"}
    assert json.loads((tmp_path / "thumbs.json").read_text()) == {new: "small"}


def test_the_ground_is_as_measured_up_to_the_edge_of_a_place():
    """Radar heights around a place include roofs. They must not raise the ground in it, and mustn't leave a step."""
    code = """
        import { setFrame } from './site/public/js/flat.js';
        import { setTerrain, elevGrid } from './site/public/js/terrain.js';
        const flat = (w, h, metres) => ({ a: new Uint16Array(w * h).fill((metres + 50) * 10), w, h });
        setFrame({ origin: [1000, 2000] });
        setTerrain([1000, 2000, 1400, 2400], [flat(200, 200, 10), flat(344, 344, 14), flat(2, 2, 0)]);
        console.log(JSON.stringify([200, 399, 400, 401, 475, 550, 900].map((x) => elevGrid(x, 200))));
    """
    command = ["node", "--input-type=module", "-e", code]
    heights = json.loads(subprocess.run(command, cwd=ROOT, capture_output=True, text=True, check=True).stdout)
    assert heights == pytest.approx([10, 10, 10, 10.03, 12, 14, 14], abs=0.01)


@pytest.mark.parametrize("most", [200, 100, 70])
def test_the_ground_for_the_weather_is_where_the_survey_has_it(most):
    """It says how far each part of a wall is above the ground, and a phone gets fewer points of it."""
    code = f"""
        import {{ setFrame }} from './site/public/js/flat.js';
        import {{ setTerrain, elevGrid, groundPicture }} from './site/public/js/terrain.js';
        const slope = {{ a: Uint16Array.from({{ length: 40000 }}, (_, i) => 500 + (i % 200) * 5 + Math.floor(i / 200) * 3), w: 200, h: 200 }};
        setFrame({{ origin: [1000, 2000] }});
        setTerrain([1000, 2000, 1400, 2400], [slope, {{ a: new Uint16Array(4), w: 2, h: 2 }}, {{ a: new Uint16Array(4), w: 2, h: 2 }}]);
        const {{ data, width, height, at: [west, north, step] }} = groundPicture({most});
        const c = 20, r = 31; // the middle of one of its points
        const both = [data[r * width + c] / 10 - 50, elevGrid(west + (c + 0.5) * step, north - (r + 0.5) * step)];
        console.log(JSON.stringify([...both, Math.max(width, height)]));
    """
    command = ["node", "--input-type=module", "-e", code]
    ours, survey, long = json.loads(subprocess.run(command, cwd=ROOT, capture_output=True, text=True, check=True).stdout)
    assert ours == pytest.approx(survey, abs=0.01)
    assert long <= most
