"""Spots to look from: what may be one, and what everybody is told about them."""

import json
import shutil

import pytest

from pipeline import downloads, screenshots
from pipeline.check import Report, check_place
from pipeline.page import make_page
from pipeline.pages import pages
from pipeline.place import PLACES, Place
from pipeline.scene import Scene
from pipeline.schema import problems
from pipeline.tidy import place_index

SPOT = "sundial-from-the-lawn"


def viewpoint(place, away=(0, -20), **view):
    """One that looks at the sundial from so many metres away."""
    dial = next(b for b in place.buildings if b.id == "sundial")
    x, y = place.grid.to_grid(dial.feature["geometry"]["coordinates"][:2])
    stands, looks = ([round(float(v), 7) for v in place.grid.to_lonlat(at)] for at in ((x + away[0], y + away[1]), (x, y)))
    known = {"basis": "photographs", "sources": ["wikimedia-commons"]}
    return {
        "type": "Feature",
        "id": SPOT,
        "geometry": {"type": "Point", "coordinates": list(stands)},
        "properties": {
            "name": "The sundial from the lawn",
            "group": "Viewpoints",
            "description": "The sundial, with the lake behind it.",
            "how": "Chosen for this test.",
            "evidence": {"position": known, "description": known},
            "view": {"from": stands, "to": looks} | view,
        },
    }


@pytest.fixture
def folder(tmp_path):
    """A copy of Clumber Park with nothing in it but the sundial."""
    copy = tmp_path / "clumber-park"
    (copy / "buildings").mkdir(parents=True)
    for name in ("place.json", "datapackage.json", "photos.csv", "buildings/sundial.geojson", "buildings/sundial.scad"):
        shutil.copy(PLACES / "clumber-park" / name, copy / name)
    return copy


def put(folder, feature):
    guide = json.loads((PLACES / "clumber-park/guide.geojson").read_text()) | {"features": [feature]}
    (folder / "guide.geojson").write_text(json.dumps(guide))
    settings = json.loads((folder / "place.json").read_text())
    (folder / "place.json").write_text(json.dumps(settings | {"guide": ["sundial", feature["id"]]}))
    return Place(folder)


def said(folder, feature):
    put(folder, feature)
    report = Report()
    check_place(folder, report)
    return "\n".join(report.problems)


def test_a_good_one_passes(folder):
    assert said(folder, viewpoint(Place(folder))) == ""
    assert said(folder, viewpoint(Place(folder), height=12)) == ""
    assert said(folder, viewpoint(Place(folder), to_height=5)) == ""


@pytest.mark.parametrize("end", ["from", "to"])
def test_it_needs_both_ends(folder, end):
    spot = viewpoint(Place(folder))
    del spot["properties"]["view"][end]
    assert f"needs '{end}'" in said(folder, spot)


def test_the_two_kinds_of_view_are_not_mixed(folder):
    spot = viewpoint(Place(folder))
    spot["properties"]["group"] = "Gardens"
    assert "view" in said(folder, spot)
    spot = viewpoint(Place(folder), zoom=18)
    assert "zoom" in said(folder, spot)


def test_it_stands_in_one_place(folder):
    spot = viewpoint(Place(folder))
    spot["geometry"]["coordinates"][0] += 0.001
    assert "stands at one point in 'geometry' and at another in 'from'" in said(folder, spot)


def test_it_looks_at_something_further_away_than_its_feet(folder):
    assert "less than 5 m away" in said(folder, viewpoint(Place(folder), away=(0, -3)))


def test_it_stands_in_the_place(folder):
    assert "outside the place's 'extent'" in said(folder, viewpoint(Place(folder), away=(0, -90000)))


def test_it_does_not_stand_inside_a_building_unless_it_is_above_it(folder):
    spot = viewpoint(Place(folder), away=(0, 0), height=0.5)
    spot["properties"]["view"]["to"][1] += 0.001
    assert "stands inside sundial, or under it" in said(folder, spot)
    spot["properties"]["view"]["height"] = 30
    assert "inside" not in said(folder, spot)


@pytest.fixture
def place(folder):
    return put(folder, viewpoint(Place(folder)))


def test_the_published_files_say_where_it_stands(place, tmp_path):
    (built := tmp_path / "built").mkdir()
    made = {path.name: json.loads(path.read_text()) for path in downloads.write_downloads(built, place)}
    top, spot = made["place.json"], made[f"{SPOT}.json"]
    assert [each["name"] for each in top["viewpoints"]] == ["The sundial from the lawn"]
    assert [each["name"] for each in top["things"]] == ["Sundial"]
    assert spot["properties"]["group"] == "Viewpoints" and spot["properties"]["view"]["height"] == 1.6
    assert spot["properties"]["view"]["from"] == spot["geometry"]["coordinates"]
    assert problems(top, "published-place") == [] and problems(spot, "published-feature") == []


def test_the_published_files_say_how_high_it_looks_if_it_does(folder):
    assert "to_height" not in downloads.viewpoint(viewpoint(Place(folder))["properties"]["view"])
    view = downloads.viewpoint(viewpoint(Place(folder), to_height=5)["properties"]["view"])
    assert view["to_height"] == 5 and view["height"] == 1.6


def test_a_place_without_any_is_published_as_before(folder):
    (folder / "place.json").write_text(json.dumps(json.loads((folder / "place.json").read_text()) | {"guide": ["sundial"]}))
    assert "viewpoints" not in downloads.about(Place(folder))


def test_it_is_not_a_part_of_the_place(place):
    made = pages(place, make_page(place, Scene(place).everything()))
    assert SPOT in made["things"]
    held = made["place"]["schema_org"]["@graph"][1]["containsPlace"]
    assert [each["name"] for each in held] == ["Sundial"]


def test_a_picture_is_taken_from_it(place):
    name, shot = screenshots._viewpoints(place)[SPOT]
    assert name == "The sundial from the lawn"
    assert shot() == {"view": place.guide[0]["properties"]["view"]}


def test_the_readme_lists_it_apart(place):
    page = place_index(place)
    assert f"## Viewpoints\n\nThese are in [guide.geojson](guide.geojson).\n\n- The sundial from the lawn (`{SPOT}`)" in page
    assert "Gardens and landscape" not in page


def give_a_room(folder):
    """Makes the sundial a room, as far as its file says."""
    path = folder / "buildings/sundial.geojson"
    dial = json.loads(path.read_text())
    dial["model"] = {**dial["model"], "parts": [{"id": "room", "name": "Room", "where": "inside"}]}
    path.write_text(json.dumps(dial))
    shape = folder / "buildings/sundial.scad"
    shape.write_text('use <openheritage-1.scad>\npart("room") material("old-plaster") translate([-3, -3, 0]) cube([6, 6, 3]);\n')


def test_one_in_a_room_says_which(folder):
    give_a_room(folder)
    spot = viewpoint(Place(folder), away=(0, -2), to_height=1, inside="sundial")
    assert "viewpoint" not in said(folder, spot) and SPOT not in said(folder, spot)
    assert downloads.viewpoint(spot["properties"]["view"])["inside"] == "sundial"


def test_a_room_has_to_be_there_and_around_it(folder):
    assert "isn't a building in the guide" in said(folder, viewpoint(Place(folder), inside="sundial"))  # which has no room
    assert "isn't a building in the guide" in said(folder, viewpoint(Place(folder), inside="chapel"))
    give_a_room(folder)
    assert "stands outside sundial" in said(folder, viewpoint(Place(folder), inside="sundial"))
