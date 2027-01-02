"""What the browser says about a map, in words that help. Opening one for real is what the check does on GitHub."""

import html
import json
import subprocess
import urllib.error

import pytest

from pipeline import opens

FINE = {"stands": 3, "share": 0.2, "surface": 2.0, "name": "cross"}
SHADER = """THREE.WebGLProgram: Shader Error 0 - VALIDATE_STATUS false

Material Name:
FRAGMENT
ERROR: 0:72: '1.' : syntax error

  71: bool tuft=false;
> 72: abs(vMat--1.)<.5
"""

# Runs what is first on the page, without a browser, and prints what it tells us about each of these errors
TELLS = """
  const [script, errors] = process.argv.slice(1);
  const hears = {}, told = [];
  globalThis.addEventListener = (kind, hear) => (hears[kind] = hear);
  globalThis.fetch = (to, { body }) => told.push(JSON.parse(body));
  new Function(script)();
  for (const { own, ...error } of JSON.parse(errors)) {
    if (own) error.target.onerror = () => {};
    hears.error(error);
  }
  console.log(JSON.stringify(told));
"""


def tells(*errors):
    script = opens.SAYS.removeprefix("<script>").removesuffix("</script>")
    command = ["node", "--input-type=module", "-e", TELLS, script, json.dumps(errors)]
    return json.loads(subprocess.run(command, capture_output=True, text=True, timeout=60, check=True).stdout)


def test_a_picture_that_the_site_can_do_without_is_no_fault():
    assert tells({"target": {"tagName": "IMG", "src": "/img/logos/a.svg"}, "own": True}) == []


def test_anything_else_that_is_missing_or_goes_wrong_is_a_fault():
    assert tells({"target": {"tagName": "IMG", "src": "/a.jpg"}}) == ["/a.jpg didn't load"]
    assert tells({"target": {"tagName": "LINK", "href": "/a.css"}}) == ["/a.css didn't load"]
    assert tells({"target": {"tagName": "SCRIPT", "src": "/a.js"}, "own": True}) == ["/a.js didn't load"]
    assert tells({"target": {}, "own": True, "message": "No map", "filename": "/a.js", "lineno": 3}) == ["No map (/a.js:3)"]


def test_a_map_that_is_drawn_has_no_faults():
    assert opens.faults([], FINE) == []
    assert opens.faults([], {"stands": 0}) == []  # nothing stands there, so nothing is missing


def test_a_program_that_the_graphics_card_turned_down_is_a_fault_even_if_the_map_opens():
    said = opens.faults([SHADER, SHADER], FINE)
    assert said == ["THREE.WebGLProgram: Shader Error 0 - VALIDATE_STATUS false\n  ERROR: 0:72: '1.' : syntax error"]


def test_buildings_that_are_not_drawn_are_a_fault_even_if_nothing_is_said():
    assert opens.faults([], FINE | {"share": 0.0}) == ["The buildings aren't drawn. It looked at cross"]


def test_a_place_with_only_a_long_hedge_is_judged_by_how_little_a_hedge_covers():
    hedge = FINE | {"surface": 0.04, "share": 0.0018}  # as at Badbury Rings
    assert opens.faults([], hedge) == []
    assert opens.faults([], hedge | {"share": 0.0}) == ["The buildings aren't drawn. It looked at cross"]


def test_a_map_that_never_opens_is_a_fault():
    assert opens.faults([], None) == ["The map didn't finish loading"]


def test_the_public_page_says_where_the_files_are(monkeypatch):
    latest = {"model": "/place/a/model", "versions": {"model": "1"}}
    settings = '<script type="application/json" id="settings">{}</script>'
    pages = [settings.format(json.dumps({"latest": latest})), f'<html data-latest="{html.escape(json.dumps(latest))}">']
    for page in pages:
        monkeypatch.setattr(opens, "from_the_web", lambda address, page=page: (page.encode(), "text/html"))
        assert opens.published("a") == latest
    monkeypatch.setattr(opens, "from_the_web", lambda address: (settings.format("{}").encode(), "text/html"))
    with pytest.raises(opens.NotOnline):
        opens.published("a")


def test_a_place_that_is_not_online_yet_is_no_fault_but_a_broken_site_is(monkeypatch):
    def answers(code):
        def ask(address):
            raise urllib.error.HTTPError(address, code, "", {}, None)

        monkeypatch.setattr(opens, "from_the_web", ask)

    answers(404)
    with pytest.raises(opens.NotOnline):
        opens.published("a")
    answers(500)
    with pytest.raises(opens.Problem) as broken:
        opens.published("a")
    assert not isinstance(broken.value, opens.NotOnline)
