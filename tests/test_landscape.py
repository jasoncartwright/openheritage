"""The landscape: which steps are done again, and how a garden is planted."""

import json
from pathlib import Path
from types import SimpleNamespace

import numpy as np
import pytest
from shapely.geometry import LineString

from pipeline.check import Report, check_garden_files, check_planting, check_woods
from pipeline.landscape import steps
from pipeline.place import PLACES, Place
from pipeline.shapes import Problem
from pipeline.upgrade import newest

GARDEN = PLACES / "clumber-park/gardens/walled-garden.geojson"


@pytest.fixture
def ran(tmp_path, monkeypatch):
    """The steps that were done, without doing them. `ran.change` changes a field of place.json."""
    from pipeline import landscape

    done = []
    settings = json.loads((PLACES / "clumber-park/place.json").read_text())
    for name, folder in {"BUILD": "", "DOWNLOADS": "downloads", "WORK": "work", "COUNTRY": "downloads/country"}.items():
        monkeypatch.setattr(landscape, name, tmp_path / folder)
        if hasattr(steps, name):
            monkeypatch.setattr(steps, name, tmp_path / folder)
    monkeypatch.setattr(steps, "find_spec", lambda name: True)
    monkeypatch.setattr(Place, "settings", settings)

    def pretend(name, slug):
        done.append(name)
        folder = tmp_path / ("downloads/clumber-park" if steps.STEPS[name].downloads else "work/clumber-park")
        made = folder / {"fetch": "osm.json", "satellite": "satellite.npz"}.get(name, f"{name}.npy")
        if not made.exists() or not steps.STEPS[name].downloads:
            made.write_text(name)
        return 1.5

    monkeypatch.setattr(steps, "_apart", pretend)

    class Ran:
        folder = tmp_path
        change = staticmethod(settings.update)

        def __call__(self, *wanted, photos=True):
            done.clear()
            steps.run("clumber-park", wanted, photos=photos)
            self.photos = "photos" in done
            return [name for name in done if not steps.STEPS[name].downloads]

    return Ran()


def test_a_second_run_has_nothing_to_make(ran):
    assert ran() == ["laser", "trees", "ground", "tiles", "rocks", "features"]
    assert ran() == []


def test_only_what_depends_on_a_change_is_made_again(ran):
    ran()
    ran.change(walks=[])
    assert ran() == ["features"]
    ran.change(sun={"azimuth": 180, "altitude": 30})
    assert ran() == ["ground", "tiles", "rocks"]


def test_a_new_download_or_a_lost_file_is_noticed(ran):
    ran()
    (ran.folder / "downloads/clumber-park/osm.json").write_text("a newer copy")
    assert ran() == ["laser", "trees", "ground", "tiles", "rocks", "features"]
    (ran.folder / "work/clumber-park/trees.npy").unlink()
    assert "trees" in ran()


def test_photographs_can_be_left_for_later(ran):
    ran(photos=False)
    made = ran.folder / "clumber-park/made.json"
    assert not ran.photos and list(json.loads(made.read_text())) == ["landscape"]
    ran()
    assert ran.photos and sorted(json.loads(made.read_text())) == ["landscape", "photo"]


def test_a_step_can_be_asked_for(ran):
    with pytest.raises(Problem, match="trees needs fetch and satellite and laser first"):
        ran("trees")
    ran()
    assert ran("trees") == ["trees"]


def test_old_downloads_are_not_used_for_a_new_area(ran):
    ran()
    ran.change(extent=[460000, 372000, 466000, 378000])
    with pytest.raises(Problem, match="Delete them from build/downloads"):
        ran()


@pytest.mark.parametrize(
    "edit, words",
    [
        (lambda f: _first(f, "outline").update(kind="edge"), "'edge' isn't one of the choices"),
        (lambda f: f["features"].pop(0), "needs one feature of the kind 'outline'"),
        (lambda f: _first(f, "row")["layout"].pop("spacing"), "needs 'spacing': Metres from one plant to the next"),
        (lambda f: _first(f, "row")["plants"][0].update(plant="triffid"), "'triffid' isn't in data/models/shared/plants"),
        (lambda f: _first(f, "orchard")["plants"][0].pop("height"), "needs a 'height' for apple"),
        (lambda f: _first(f, "row").pop("evidence"), "needs to say how 'plants' is known"),
        (lambda f: f["features"][1].update(id="outline"), "two features have the id 'outline'"),
        (lambda f: f.update(id="kitchen-garden"), "Make it 'walled-garden'"),
        (lambda f: f["features"][1]["geometry"]["coordinates"].append(_ring(f, 1)), "has a hole in it"),
        (lambda f: _ring(f, 1).insert(2, _ring(f, 1).pop(1)), "crosses or touches itself"),
        (lambda f: [point.reverse() for point in _ring(f, 0)], "is outside the place's 'extent'"),
        (lambda f: [point.reverse() for point in _ring(f, 1)], "outside the garden's outline"),
        (lambda f: [point.__setitem__(0, point[0] - 0.01) for point in _ring(f, 1)], "outside the garden's outline"),
        (lambda f: _first(f, "row")["evidence"].update(plant={"basis": "guess"}), "'plant' isn't one of the choices"),
        (lambda f: f["evidence"].pop("layout"), "needs to say how 'layout' is known"),
        (lambda f: f["evidence"].pop("heights"), "needs to say how 'heights' is known"),
        (lambda f: _first(f, "row")["evidence"]["plants"].update(note="Seen on Google Maps"), "Google"),
        (
            lambda f: _first(f, "row")["evidence"]["plants"].update(sources=["a-book"]),
            "'a-book' isn't in this place's datapackage.json",
        ),
        (lambda f: f.pop("how"), "needs 'how'"),
    ],
)
def test_mistakes_in_a_garden(tmp_path, edit, words):
    folder = tmp_path / "clumber-park"
    (folder / "gardens").mkdir(parents=True)
    for name in ("place.json", "datapackage.json", "guide.geojson"):
        (folder / name).write_text((GARDEN.parent.parent / name).read_text())
    garden = json.loads(GARDEN.read_text())
    edit(garden)
    (folder / "gardens/walled-garden.geojson").write_text(json.dumps(garden))
    report = Report()
    check_garden_files(folder, report)
    if not report.problems:
        check_planting(Place(folder), report)
    assert words in "\n".join(report.problems)


def _ring(garden, number):
    return garden["features"][number]["geometry"]["coordinates"][0]


def _first(garden, kind):
    return next(f["properties"] for f in garden["features"] if f["properties"]["kind"] == kind)


@pytest.fixture
def garden():
    """The walled garden without its orchards, which need the laser survey."""
    pytest.importorskip("rasterio")
    from pipeline.landscape.gardens import Garden

    place = Place(PLACES / "clumber-park")
    garden = Garden(GARDEN, place.library, place.grid)
    garden.features = [f for f in garden.features if f["properties"]["kind"] != "orchard"]
    return garden


def test_flowers_in_a_meadow_stand_in_groups_and_the_ground_is_not_dug(garden):
    bed = next(f for f in garden.features if f["properties"].get("layout", {}).get("pattern") == "drifts")
    meadow = bed | {"id": "snowdrops", "properties": bed["properties"] | {"kind": "meadow", "plants": [{"plant": "snowdrop"}]}}
    garden.features = [garden.of_kind("outline")[0], meadow]
    plants = garden.planting(None, None)
    assert {plant[0] for plant in plants} == {"snowdrop"} and len(plants) > 10
    assert not garden.of_kind("bed")


def test_plants_stand_in_their_beds(garden):
    plants = garden.planting(None, None)
    left, top, right, bottom = garden.box(garden.of_kind("outline")[0])
    places = np.array([plant[1:3] for plant in plants])
    assert len(plants) > 1000
    assert (places > (left - 1, top - 1)).all() and (places < (right + 1, bottom + 1)).all()
    assert garden.planting(None, None) == plants, "it has to come out the same every time"


def test_changing_one_bed_leaves_the_others(garden):
    before = garden.planting(None, None)
    border = next(f for f in garden.features if f["id"] == "double-herbaceous-border-1")
    garden.features = [f for f in garden.features if f is not border]
    after = garden.planting(None, None)
    assert len(after) < len(before) and set(after) < set(before)


def test_low_plants_are_at_the_front(garden):
    """The border faces the path to its right, so that is the front."""
    garden.features = [f for f in garden.features if f["id"] == "double-herbaceous-border-1"]
    across, height = np.array([(plant[1], plant[3]) for plant in garden.planting(None, None)]).T
    middle = np.median(across)
    assert height[across > middle].mean() < 0.75 * height[across < middle].mean()


def test_the_garden_format_is_upgraded_too():
    assert newest("garden") == json.loads(GARDEN.read_text())["format"]


def test_grass_under_a_bare_tree_does_not_make_it_evergreen():
    pytest.importorskip("scipy")
    from pipeline.landscape import trees

    outside, conifer, broadleaved = 0, 1, 2
    greenness = np.array([0.85, 0.85, 0.75, 0.70, 0.88])
    through = np.array([1.00, 0.50, 0.98, 0.55, np.nan])
    wood = np.array([outside, outside, broadleaved, conifer, outside])
    assert trees.keeps(greenness, through, wood).tolist() == [False, True, False, True, True]


def test_the_inventory_decides_what_is_evergreen_where_no_laser_saw_it():
    pytest.importorskip("scipy")
    from pipeline.landscape import trees

    shaded, unseen, wood = np.array([0.4, 0.4, 0.9, 0.9]), np.full(4, np.nan), np.array([1, 0, 2, 0])
    assert trees.keeps(shaded, unseen, wood).tolist() == [True, False, False, True]


def test_the_face_of_a_cliff_is_not_a_tree():
    trees = pytest.importorskip("pipeline.landscape.trees")
    ground = np.zeros((20, 40), "f4")
    ground[:, 20:] = 30
    ground[:, 30:] += np.arange(10) * 0.8  # a steep slope above it
    survey = np.zeros_like(ground)
    survey[5, 19], survey[5, 18], survey[5, 10], survey[5, 35] = 30, 34, 12, 7  # the face, twice, and two trees
    kept = np.where(trees.of_a_cliff(survey, ground), 0, survey)
    assert sorted(kept[kept > 0]) == [7, 12]
    foot, field = 17, 5  # a strip of the face and a tree, each with a narrow crown, and a tree with a wide one
    columns, spreads = np.array([foot, field, foot]), np.array([1, 1, 4])
    assert trees.slivers(ground, np.full(3, 9), columns, np.full(3, 12), spreads).tolist() == [True, False, False]


def test_the_sharp_ground_ends_without_a_straight_line():
    pytest.importorskip("scipy")
    from pipeline.landscape import tiles

    place = (450000, 250000, 450400, 250400)  # a small one, whose finest picture goes right to its edge
    along = np.arange(0.5, 400)
    shown = tiles._fade(*np.meshgrid(place[0] + along, place[1] + along), place, tiles._edge(place))
    assert shown[[0, -1]].max() < 0.01 and shown[:, [0, -1]].max() < 0.01 and shown[120:280, 120:280].min() == 1
    halfway = (shown[:200] > 0.5).argmax(axis=0)[100:300]
    assert np.ptp(halfway) > 15, "it wavers"
    assert np.abs(np.diff(shown, axis=0)).max() < 0.06, "and nowhere is it sudden"


def test_a_tree_that_a_photograph_shows_is_named(capsys):
    pytest.importorskip("scipy")
    from scipy.spatial import cKDTree

    from pipeline.geo import grid_of
    from pipeline.landscape.trees import pick

    grid = grid_of("England")
    trunks = cKDTree([[355148.0, 309902.0], [355160.0, 309902.0]])
    near, far = grid.to_lonlat([[355150.0, 309904.0], [355300.0, 309904.0]])
    kind, known = np.array([0, 0]), np.array([0, 0])
    pick({"plant": "oak", "at": [near, far]}, grid, trunks, {"conifer": 0, "oak": 1}, kind, known)
    assert kind.tolist() == [1, 0]
    assert "no tree at" in capsys.readouterr().out


def test_a_tree_on_openstreetmap_gets_the_plant_of_its_species():
    pytest.importorskip("scipy")
    from scipy.spatial import cKDTree

    from pipeline.landscape.trees import _single

    species = ["Tilia × europaea", "Carpinus betulus", "Fagus sylvatica 'Atropurpurea'", "Fagus sylvatica", "Sequoiadendron giganteum",
               "Populus nigra 'Italica'", "Populus alba", "Quercus ilex", "Juglans regia"]  # fmt: skip
    plants = Place(PLACES / "clumber-park").library.plants
    names = list(plants)
    osm = SimpleNamespace(
        nodes=range(len(species)),
        tags=[{"natural": "tree", "species": each} for each in species],
        point=lambda node: (node * 50.0, 0.0),
    )
    kind, known = np.full(len(species), names.index("broadleaf")), np.zeros(len(species), int)
    _single(osm, plants, {name: i for i, name in enumerate(names)}, cKDTree([osm.point(node) for node in osm.nodes]), kind, known)
    assert [names[i] for i in kind] == ["common-lime", "hornbeam", "copper-beech", "beech", "giant-redwood",
                                        "lombardy-poplar", "poplar", "holm-oak", "broadleaf"]  # fmt: skip


def test_a_listed_tree_gets_its_plant_and_two_never_share_one():
    pytest.importorskip("scipy")
    from scipy.spatial import cKDTree

    from pipeline.geo import grid_of
    from pipeline.landscape.trees import _listed

    grid = grid_of("England")
    plants = Place(PLACES / "clumber-park").library.plants
    names = list(plants)
    spots = [[515000.0, 168000.0], [515020.0, 168000.0], [515040.0, 168000.0], [515060.0, 168000.0]]
    # The first two are both nearest to the first trunk, nothing in the library looks like the third, and the last is too far away.
    written = [("Quercus robur", 1.0), ("Tilia europaea", 2.0), ("Juglans nigra", 20.0), ("Cedrus atlantica", 41.0)]
    written.append(("Fagus sylvatica", 67.0))
    places = grid.to_lonlat([[515000.0 + across, 168000.0] for _, across in written])
    listed = [{"species": name, "longitude": str(at[0]), "latitude": str(at[1])} for (name, _), at in zip(written, places)]
    kind, known = np.full(4, names.index("conifer")), np.full(4, 2)
    found = _listed(listed, plants, {name: i for i, name in enumerate(names)}, grid, cKDTree(spots), kind, known)
    assert [names[i] for i in kind] == ["oak", "conifer", "cedar", "conifer"]
    assert known.tolist() == [0, 2, 0, 2] and found == 2


def test_a_tree_with_a_recorded_kind_is_told_from_one_that_is_only_broadleaved():
    from pipeline.landscape.trees import GUESSED, RECORDED, UNKNOWN, _named

    number = {"broadleaf": 0, "conifer": 1, "oak": 2}
    kind, known = np.array([2, 0, 1, 2, 0]), np.array([RECORDED, RECORDED, RECORDED, GUESSED, UNKNOWN])
    assert _named(kind, known, number).tolist() == [True, False, False, False, False]


def test_names_that_are_not_written_as_ours_are_known():
    from pipeline.landscape.trees import _latin, _plant_of

    latin = _latin(Place(PLACES / "clumber-park").library.plants)
    written = ["Betula pendula", "Cedrus libani", "Pinus nigra", "Fraxinus excelsior 'Jaspidea'", "Betula jacquemontii",
               "Fraxinus", "Fraxinus ornus", "Prunus", "Magnolia × soulangeana", "Magnolia grandiflora 'Exmouth'",
               "Sophora japonica", "Rhododendron ponticum", "Rhododendron luteum"]  # fmt: skip
    assert [_plant_of(name, latin) for name in written] == [
        "silver-birch", "cedar", "corsican-pine", "ash", "himalayan-birch", "ash", None, None, "magnolia", None,
        "pagoda-tree", "rhododendron", "azalea"]  # fmt: skip


def test_every_plant_has_a_form_that_the_landscape_knows():
    features = pytest.importorskip("pipeline.landscape.features")
    assert {plant["form"] for plant in Place(PLACES / "clumber-park").library.plants.values()} <= set(features.FORMS)


def test_a_tree_that_no_photograph_shows_can_be_left_out(capsys):
    cKDTree = pytest.importorskip("scipy.spatial").cKDTree
    from pipeline.geo import grid_of
    from pipeline.landscape.trees import _mistaken

    grid = grid_of("England")
    trunks = cKDTree([[355148.0, 309902.0], [355160.0, 309902.0]])
    points = grid.to_lonlat([[355149.0, 309903.0], [355165.0, 309902.0]])  # the second is too far from any
    assert _mistaken(points, grid, trunks, 2).tolist() == [True, False]
    assert "no tree at" in capsys.readouterr().out


def test_waves_and_boats_are_not_trees():
    pytest.importorskip("rasterio")
    from pipeline.landscape.trees import at_sea

    ground = np.array([[-3, 0.2, 0.8, 12, np.nan]])
    assert at_sea(ground, {"sea": 0}).tolist() == [[True, True, False, False, False]]
    assert not at_sea(ground, {}).any()  # low ground inland, as in the Fens, has trees


def test_walls_and_poles_are_not_trees():
    pytest.importorskip("scipy")
    from pipeline.landscape import trees

    survey, buildings = np.zeros((60, 60), "f4"), np.zeros((60, 60), bool)
    buildings[20:30, 10:50] = True
    survey[30:33, 10:50] = 9  # a wall that sticks out of the outline
    survey[12:19, 20:27] = 9  # a tree beside the building
    survey[50, 30] = 12  # a pole
    survey[45:48, 5:55] = 9  # a tall hedge, away from it
    found = trees.not_trees(survey, buildings)
    assert found[30:33, 12:48].all() and found[50, 30]
    assert not found[13:18, 21:26].any() and not found[45:48, 6:54].any()


def test_a_tree_over_a_road_has_its_trunk_beside_it():
    pytest.importorskip("scipy")
    from pipeline.landscape import trees

    roads = np.zeros((40, 40), bool)
    roads[:, 18:24] = True
    column, row = trees._trunks(np.array([10, 10, 30]), np.array([5, 19, 22]), roads)
    assert column.tolist() == [5, 17, 24] and row.tolist() == [10, 10, 30]
    roads[:, 10:40] = True
    assert trees._trunks(np.array([10]), np.array([25]), roads)[0].tolist() == [25], (
        "a tree in the middle of a square stays there"
    )


def test_a_road_is_moved_to_where_the_laser_sees_it(tmp_path):
    pytest.importorskip("scipy")
    from pipeline.geo import BRITISH
    from pipeline.landscape import ground
    from pipeline.landscape.osm import Osm

    box = (462000, 374000, 462400, 374400)
    ends = BRITISH.to_lonlat([(462200, 374010), (462200, 374390)])  # drawn 5 m west of the dark strip below
    nodes = [{"type": "node", "id": i, "lon": lon, "lat": lat} for i, (lon, lat) in enumerate(ends)]
    path = tmp_path / "osm.json"
    path.write_text(
        json.dumps({"elements": [*nodes, {"type": "way", "id": 1, "nodes": [0, 1], "tags": {"highway": "tertiary"}}]})
    )
    osm = Osm(path, BRITISH)
    unknown = np.full((400, 400), np.nan)  # not every survey has the brightness
    assert ground.straightened(osm, unknown, box) == {}
    brightness = np.full((400, 400), 250.0)
    assert ground.straightened(osm, brightness, box) == {}
    brightness[:, 202:208] = 100
    moved = ground.straightened(osm, brightness, box)["w1"]
    assert np.abs(moved[:, 0] - 462205).max() < 0.8


def test_a_railway_is_painted_on_the_ground_but_not_under_its_bridge_or_tunnel(tmp_path):
    pytest.importorskip("scipy")
    from pipeline.geo import BRITISH
    from pipeline.landscape import ground
    from pipeline.landscape.osm import Osm

    ends = BRITISH.to_lonlat([(190000 + 100 * i, 780000) for i in range(5)])
    nodes = [{"type": "node", "id": i, "lon": lon, "lat": lat} for i, (lon, lat) in enumerate(ends)]
    tags = [{"railway": "rail"}, {"railway": "rail", "bridge": "viaduct"}, {"railway": "rail", "tunnel": "yes"}]
    tags += [{"railway": "abandoned"}]
    ways = [{"type": "way", "id": i + 1, "nodes": [i, i + 1], "tags": each} for i, each in enumerate(tags)]
    path = tmp_path / "osm.json"
    path.write_text(json.dumps({"elements": [*nodes, *ways]}))
    [track] = ground.surfaces(Osm(path, BRITISH), {})["ballast"]
    west, south, east, north = track.bounds
    assert east < 190103 and 3 < north - south < 5


def _coarse(path, places, ways, **more):
    """What `shelved` makes of a hillside that rises 30 m to the north, with these ways on it."""
    from pipeline.geo import BRITISH
    from pipeline.landscape.osm import Osm
    from pipeline.landscape.shelves import shelved

    corners = BRITISH.to_lonlat([(190000 + x, 780000 + y) for x, y in places])
    nodes = [{"type": "node", "id": i, "lon": lon, "lat": lat} for i, (lon, lat) in enumerate(corners)]
    ways = [{"type": "way", "id": i + 1, "nodes": each, "tags": tags} for i, (each, tags) in enumerate(ways)]
    path.write_text(json.dumps({"elements": [*nodes, *ways]}))
    hillside = np.repeat(np.linspace(30, 0, 100, dtype="f4")[:, None], 200, axis=1)
    box = 190000, 780000, 190200, 780100
    nowhere = np.zeros(hillside.shape, bool)
    assert np.array_equal(shelved(hillside, nowhere, Osm(path, BRITISH), box, 1), hillside)  # a survey is left alone
    return hillside, shelved(hillside, ~nowhere, Osm(path, BRITISH), box, 1, **more)


def test_beyond_the_coast_the_gaps_in_a_survey_are_under_the_sea(tmp_path):
    pytest.importorskip("scipy")
    coast = [((0, 1, 2), {"natural": "coastline"})]  # land is on the left of a coast, so to the north of this one
    natural, plain = _coarse(tmp_path / "osm.json", [(-5, 50), (120, 40), (205, 50)], coast)
    assert np.array_equal(plain, natural)  # a place that has no sea
    _, wet = _coarse(tmp_path / "osm.json", [(-5, 50), (120, 40), (205, 50)], coast, sea=1.2)
    assert np.array_equal(wet[:47], natural[:47]) and natural[63].min() > 8
    assert wet[63:].max() < 1.2


def test_the_ground_is_banked_up_to_a_railway_bridge_whose_height_is_known(tmp_path):
    pytest.importorskip("scipy")
    line = [(5, 50), (100, 50), (150, 50), (195, 50)]
    ways = [((0, 1), {"railway": "rail"}), ((1, 2), {"railway": "rail", "bridge": "viaduct"}), ((2, 3), {"railway": "rail"})]
    natural, plain = _coarse(tmp_path / "osm.json", line, ways)
    _, banked = _coarse(tmp_path / "osm.json", line, ways, bridges=[{"osm": "w2", "height": 25}])
    assert plain[50, 98] == pytest.approx(natural[50, 98], abs=1)
    assert banked[50, 98] == pytest.approx(25, abs=0.5)
    assert banked[50, 20] == pytest.approx(25 - 80 / 50, abs=0.5)  # it falls away gently along the line
    assert banked[50, 125] == natural[50, 125]  # and not under the middle of the bridge



def test_a_station_is_level_where_only_a_coarse_map_has_heights(tmp_path):
    pytest.importorskip("scipy")
    from pipeline.landscape.shelves import PLATFORM

    platform, house = [(80, 52), (120, 52), (120, 56), (80, 56)], [(90, 64), (110, 64), (110, 69), (90, 69)]
    hillside, cut = _coarse(
        tmp_path / "osm.json",
        [(0, 50), (200, 50), *platform, *house, (88, 60), (112, 60)],
        [
            ([0, 1], {"railway": "rail"}),
            ([2, 3, 4, 5, 2], {"railway": "platform"}),
            ([6, 7, 8, 9, 6], {"building": "yes"}),
            ([10, 11], {"railway": "rail"}),
        ],
    )
    rails = cut[49, 100]
    assert np.ptp(cut[48:52, 100]) < 0.1 < np.ptp(hillside[48:52, 100])
    assert cut[45, 100] == pytest.approx(rails + PLATFORM, abs=0.1)
    assert cut[33, 100] == pytest.approx(rails, abs=0.1)  # the building in the yard behind it
    assert cut[39, 100] == pytest.approx(rails, abs=0.1)  # and a siding there
    assert np.array_equal(cut[:5], hillside[:5]) and np.array_equal(cut[-5:], hillside[-5:])


def test_a_lake_is_level_to_its_shore_where_only_a_coarse_map_has_heights(tmp_path):
    pytest.importorskip("scipy")
    hillside, cut = _coarse(
        tmp_path / "osm.json",
        [(20, 5), (180, 5), (180, 30), (20, 30)],
        [([0, 1, 2, 3, 0], {"natural": "water"})],
    )
    assert cut[72, 100] == pytest.approx(cut[80, 100])
    assert np.all(np.diff(cut[:70, 100]) < 0)  # the land rises from it all the way
    assert cut[65, 100] < cut[72, 100] + 1 < hillside[65, 100]
    assert np.allclose(cut[:5], hillside[:5])


def test_a_square_is_painted_as_what_it_is_made_of(tmp_path):
    pytest.importorskip("scipy")
    from pipeline.geo import BRITISH
    from pipeline.landscape import ground
    from pipeline.landscape.osm import Osm

    square = {"highway": "pedestrian", "area": "yes"}
    tags = [square | {"surface": "asphalt"}, square | {"surface": "paving_stones"}, square, square | {"surface": "grass"}]
    tags += [{"area:highway": "tertiary"}, {}]
    nodes, ways = [], []
    for i, each in enumerate(tags):
        corners = [(325000 + 50 * i + x, 673000 + y) for x, y in ((0, 0), (20, 0), (20, 20), (0, 20))]
        nodes += [
            {"type": "node", "id": 4 * i + k, "lon": lon, "lat": lat} for k, (lon, lat) in enumerate(BRITISH.to_lonlat(corners))
        ]
        ways.append({"type": "way", "id": i, "nodes": [4 * i, 4 * i + 1, 4 * i + 2, 4 * i + 3, 4 * i], "tags": each})
    outline = [{"type": "way", "ref": len(tags) - 1, "role": "outer"}]
    court = {
        "type": "relation",
        "id": 1,
        "members": outline,
        "tags": {"type": "multipolygon", "highway": "pedestrian", "surface": "sett"},
    }
    path = tmp_path / "osm.json"
    path.write_text(json.dumps({"elements": [*nodes, *ways, court]}))
    found = ground.surfaces(Osm(path, BRITISH), {})
    assert {surface: len(shapes) for surface, shapes in found.items() if shapes} == {"asphalt": 2, "sett": 2, "gravel": 1}


def test_a_paved_square_and_a_small_lawn_are_painted_as_what_they_are(tmp_path):
    pytest.importorskip("scipy")
    from pipeline.geo import BRITISH
    from pipeline.landscape import ground
    from pipeline.landscape.osm import Osm

    nodes, ways = [], []
    squares = [({"highway": "pedestrian", "area": "yes", "surface": "sett"}, 20), ({"landuse": "grass"}, 30)]
    for tags, across in [*squares, ({"highway": "pedestrian", "area": "yes"}, 40), ({"leisure": "park"}, 400)]:
        first = len(nodes)
        ring = BRITISH.to_lonlat([(533000 + x * across, 180000 + y * across) for x, y in ((0, 0), (1, 0), (1, 1), (0, 1))])
        nodes += [{"type": "node", "id": first + i, "lon": lon, "lat": lat} for i, (lon, lat) in enumerate(ring)]
        ways.append({"type": "way", "id": len(ways) + 1, "nodes": [first, first + 1, first + 2, first + 3, first], "tags": tags})
    path = tmp_path / "osm.json"
    path.write_text(json.dumps({"elements": [*nodes, *ways]}))
    painted = {name: [round(s.area) for s in shapes] for name, shapes in ground.surfaces(Osm(path, BRITISH), {}).items() if shapes}
    assert {name: [round(area, -1) for area in areas] for name, areas in painted.items()} == {
        "sett": [400],
        "lawn": [900],
        "gravel": [1600],
    }  # the satellite shows a big park well enough


def test_a_dock_or_a_tidal_river_lies_between_quays_and_a_lake_does_not():
    pytest.importorskip("scipy")
    from pipeline.landscape.osm import between_quays

    assert not between_quays({"natural": "water", "name": "Clumber Lake"})
    assert all(map(between_quays, ({"tidal": "yes"}, {"water": "lock"}, {"name": "West Dock"}, {"name": "Central Basin"})))


def test_a_tree_on_openstreetmap_is_looked_for_even_where_a_satellite_sees_only_paving(tmp_path):
    pytest.importorskip("scipy")
    from pipeline.geo import BRITISH
    from pipeline.landscape import trees
    from pipeline.landscape.osm import Osm

    points = BRITISH.to_lonlat([(533020, 180030), (533040, 180030)])
    tags = {"natural": "tree"}, {"amenity": "bench"}
    nodes = [{"type": "node", "id": i, "lon": lon, "lat": lat, "tags": t} for i, ((lon, lat), t) in enumerate(zip(points, tags))]
    path = tmp_path / "osm.json"
    path.write_text(json.dumps({"elements": nodes}))
    rows, columns = trees._mapped(Osm(path, BRITISH), (533000, 180000, 533060, 180060)).nonzero()
    assert 100 < len(rows) < 125  # a circle 12 metres across
    assert abs(rows.mean() - 29.5) < 1 and abs(columns.mean() - 19.5) < 1


def test_a_loch_that_runs_off_the_download_is_still_a_shape(tmp_path):
    from shapely.geometry import box

    from pipeline.geo import BRITISH
    from pipeline.landscape.osm import Osm

    def shape(*banks, whole=False):
        """The loch's shape inside the download, from the banks that came with it. Its far end, way 99, didn't."""
        nodes, ways = [], []
        for bank in banks:
            ids = [len(nodes) + i for i in range(len(bank))]
            nodes += [{"type": "node", "id": i, "lon": lon, "lat": lat} for i, (lon, lat) in zip(ids, BRITISH.to_lonlat(bank))]
            ways.append({"type": "way", "id": len(ways) + 1, "nodes": ids})
        members = [{"type": "way", "ref": way["id"], "role": "outer"} for way in ways]
        members += [] if whole else [{"type": "way", "ref": 99, "role": "outer"}]
        loch = {"type": "relation", "id": 1, "members": members, "tags": {"natural": "water"}}
        path = tmp_path / "osm.json"
        path.write_text(json.dumps({"elements": [*nodes, *ways, loch]}))
        return Osm(path, BRITISH).area("r1").intersection(box(190000, 780000, 191000, 781000))

    head = [(189000, 780400), (190600, 780400), (190600, 780600), (189100, 780600)]
    assert shape(head).area == pytest.approx(600 * 200, rel=0.01)
    assert shape(head, whole=True).is_empty, "a mistake in the map isn't hidden"
    river = [(189000, 780400), (192000, 780400)], [(189100, 780600), (192100, 780600)]
    assert shape(*river).area == pytest.approx(1000 * 200, rel=0.01)


def test_lochs_around_a_place_are_told_from_the_edge_of_the_scene():
    pytest.importorskip("rasterio")
    from pipeline.landscape.tiles import lakes

    colours = np.full((3, 300, 300), 600, "f4")
    colours[:, 100:120, :200] = 1  # a loch
    colours[:, 105:110, 50:60] = 0  # so dark that it is nothing at all
    colours[:, 240:] = 0  # beyond the scene
    colours[:, 20:60, 250:] = 120  # weed in the sea, or a dark wood
    colours[:, 200:203, 200:203] = 1  # a shadow
    found = lakes(colours)
    assert found[110, 20] > 0.9 and found[107, 55] > 0.9
    assert found[60, 60] == 0 and found[236:].max() == 0
    assert found[40, 280] == 0 and found[201, 201] == 0


def test_notes_between_mappers_are_not_shown(tmp_path):
    from pipeline.geo import BRITISH
    from pipeline.landscape.features import _features
    from pipeline.landscape.osm import Osm

    lon, lat = BRITISH.to_lonlat([(190500, 780500)])[0]
    tags = {"tourism": "attraction", "name": "The stones", "description": "ATTENTION: entry fee"}
    path = tmp_path / "osm.json"
    path.write_text(json.dumps({"elements": [{"type": "node", "id": 1, "lon": lon, "lat": lat, "tags": tags}]}))
    job = SimpleNamespace(extent=(190000, 780000, 191000, 781000), grid=BRITISH)
    (stones,) = _features(job, Osm(path, BRITISH))
    assert stones["properties"] == {"id": "n1", "k": "point", "a": 0, "tourism": "attraction", "name": "The stones"}


def test_no_reeds_grow_where_the_tide_comes_up_a_river(tmp_path, monkeypatch):
    from shapely.geometry import box

    from pipeline.landscape import features

    monkeypatch.setattr(features, "footprints", lambda job: np.zeros((40, 40), bool))
    ground = np.repeat([[0.0] * 20 + [9.0] * 20], 40, 0)  # the western half is beside the sea
    np.savez(tmp_path / "laser.npz", ground=ground)
    job = SimpleNamespace(extent=[0, 0, 40, 40], work=tmp_path, settings={})
    osm = SimpleNamespace(ways=[])
    river, low = [box(0, 15, 40, 25)], np.full((40, 40), 1.0)
    assert features._reeds(job, osm, low, river)[1].min() < 20
    job.settings["sea"] = -1
    assert features._reeds(job, osm, low, river)[1].min() >= 24


def test_no_reeds_grow_along_water_that_has_none(tmp_path, monkeypatch):
    from shapely.geometry import box

    from pipeline.landscape import features

    monkeypatch.setattr(features, "footprints", lambda job: np.zeros((40, 40), bool))
    job = SimpleNamespace(extent=[0, 0, 40, 40], work=tmp_path, settings={})
    moat = box(0, 15, 40, 25)
    osm = SimpleNamespace(ways=[], area=lambda way: moat)
    low = np.full((40, 40), 1.0)
    assert len(features._reeds(job, osm, low, [moat])[1])
    job.settings["without_reeds"] = ["w1"]
    assert not len(features._reeds(job, osm, low, [moat])[1])


def test_waves_that_stand_by_themselves_in_the_sea_are_not_islands():
    from pipeline.landscape import laser

    ground = np.full((200, 200), -2.0, "f4")  # the sea, 0.5 m lower than the shore in the pictures
    ground[:, :40] = 10  # land
    ground[95:105, 95:105] = -1.2  # a wave
    ground[150:, 80:] = 0.1  # another flight, at high tide
    ground[20:30, 100:110] = 4  # a breakwater
    bed, _ = laser.under_the_sea(ground, ground, -1.5, 1)
    assert bed[100, 100] < -3 and bed[190, 150] < -3
    assert bed[25, 105] == 4 and (bed[:, :40] == 10).all()


def test_a_flight_at_low_tide_bares_the_shore():
    from pipeline.landscape import laser

    ground = np.full((200, 300), 1.5, "f4")  # the shore under water
    ground[:, :40], ground[:, 40:50] = 10, 2  # a cliff, and rocks below it
    surface = ground.copy()
    low = np.full((200, 300), -2.3, "f4")  # the sea at low tide
    low[:, :30], low[:, 30:40], low[:, 40:50] = 10, 12, 2.1  # the cliff has worn back since
    low[:, 50:100] = -0.5  # a beach
    low[90:110, 200:220] = -1  # a reef
    low[0, 60] = np.nan
    bared, top = laser.bared(ground, surface, low, -1.5 + laser.HIGH_WATER)
    assert (bared[:, :50] == ground[:, :50]).all() and bared[0, 60] == 1.5
    assert (bared[1:, 50:100] == -0.5).all() and (top[1:] == bared[1:]).all()
    bed, _ = laser.under_the_sea(bared, top, -1.5, 1, waves=0)
    assert bed[100, 210] == -1 and bed[50, 210] < -2


def test_trees_felled_since_the_survey_are_gone():
    from pipeline.landscape import laser

    outline = [[100, 100], [150, 100], [150, 150], [100, 150]]
    job = SimpleNamespace(grid=SimpleNamespace(to_grid=lambda points: points), settings={"felled": [outline]})
    canopy = np.full((200, 200), 12, "f4")
    left = laser.without_felled(canopy, job, (0, 0, 200, 200), 1)
    assert (left[51:99, 101:149] == 0).all() and (left[:49] == 12).all() and (left[:, :99] == 12).all()
    assert (laser.without_felled(canopy, SimpleNamespace(settings={}), (0, 0, 200, 200), 1) == 12).all()


def test_waves_in_the_survey_become_a_sea_bed():
    from pipeline.landscape.laser import under_the_sea

    ground = np.full((200, 300), 20, "f4")
    ground[:, 150:] = -2 + np.random.default_rng(1).normal(0, 0.1, (200, 150))  # the sea
    ground[50:60, 20:30] = -2  # a pit inland
    surface = ground.copy()
    surface[:, 200] += 1  # a wave
    bed, top = under_the_sea(ground, surface, -1.5, 1)
    assert (bed[:, 150:] < -1.5).all() and bed[100, 290] == pytest.approx(-4.5, abs=0.2)
    assert (top[:, 150:] == bed[:, 150:]).all(), "nothing stands on the sea"
    assert (bed[:, :150] == ground[:, :150]).all()


def test_land_in_the_coarse_map_that_the_satellite_sees_as_sea_gets_a_bed():
    from pipeline.landscape.tiles import _drowned

    ground = np.full((200, 300), 3, "f4")  # the coarse map goes on 3 m high, far out to sea
    ground[:, :100] = 20
    sea = np.zeros(ground.shape, bool)
    sea[:, 120:] = True
    sea[90:110, 200:220] = False  # a scrap that one picture took for land
    found = _drowned(ground, sea, 2, 0.3)
    assert (found[:, :120] == ground[:, :120]).all(), "the land is as it was"
    assert found[:, 130:].max() < 0.3 and found[100, 290] == pytest.approx(-2.7)
    assert np.abs(np.diff(found[100, 105:])).max() < 1, "the shore is a slope and not a step"


def test_a_long_walk_is_cut_at_the_edge_of_the_place():
    from pipeline.landscape.features import _walk

    lines = {1: np.array([[50.0, 50], [150, 50]]), 2: np.array([[0.0, 90], [40, 90]])}
    osm = SimpleNamespace(tags={}, ways=lines, line=lines.get, members={"r1": [(1, ""), (2, ""), (3, "")], "r2": [(1, "")]})
    job = SimpleNamespace(extent=[0, 0, 100, 100], origin=np.array([0, 0]))
    east = lambda walk: max(x for part in _walk(job, osm, {"osm": walk, "name": "Walk"})["parts"] for x in part[::2])
    assert east("r1") == 100 and east("r2") == 150, "a walk that is all here may leave and come back"


def test_a_walk_can_be_the_paths_it_takes():
    from pipeline.landscape.features import _walk

    lines = {"w1": np.array([[50.0, 50], [80, 50]]), "w2": np.array([[20.0, 50], [50, 50]]), "w3": np.array([[0.0, 0], [0, 9]])}
    osm = SimpleNamespace(tags={"w1": {"name": "Steps"}}, ways=lines, line=lines.get, members={})
    job = SimpleNamespace(extent=[0, 0, 100, 100], origin=np.array([0, 0]))
    made = _walk(job, osm, {"osm": "w1;w2", "name": "Up the hill"})
    assert made["full"] == "Up the hill" and len(made["parts"]) == 1, "it has our name, and the two paths make one line"
    assert {made["parts"][0][0], made["parts"][0][-2]} == {20, 80}


def test_the_sea_lies_over_its_bed():
    from pipeline.landscape.tiles import _under_sea

    ground = np.tile(np.r_[np.zeros(20), np.full(5, 12)], (4, 1))  # flat sea, then a cliff
    bed = _under_sea(ground, 100, -0.3)
    assert (bed[:, 20:] == 12).all()
    assert (bed[:, :20] < -1).all(), "or the sea would flicker on top of it"
    assert bed.min() == pytest.approx(-15.3) and (np.diff(bed[0, :20]) >= 0).all(), (
        "it falls away from the shore, but not for ever"
    )


def test_the_map_is_told_how_high_the_sea_is():
    from pipeline.landscape.features import _water

    assert _water(SimpleNamespace(settings={"sea": -0.3}), None, None) == {"level": 0, "v": [], "i": [], "sea": -0.3}
    assert "sea" not in _water(SimpleNamespace(settings={}), None, None)


def test_the_sea_stays_out_of_a_hollow_behind_a_bank():
    from pipeline.landscape.features import _water

    ground = np.full((10, 10), 3.0)
    ground[:, 7:] = -1  # the sea, which goes on to the edge
    ground[4:6, 2:4] = -2  # the way into a tunnel
    grid = SimpleNamespace(to_grid=np.array)
    settings = {"sea": 0.8, "dry": [[103, 205]]}
    job = SimpleNamespace(settings=settings, grid=grid, extent=(100, 200, 110, 210), origin=np.array([100, 200]))
    assert _water(job, None, ground)["dry"] == [[3, 5]]
    settings["dry"] = [[101, 201]]
    with pytest.raises(SystemExit, match="not lower than the sea"):
        _water(job, None, ground)
    settings["dry"] = [[108, 205]]
    with pytest.raises(SystemExit, match="edge of the place"):
        _water(job, None, ground)


def _river(tmp_path):
    """A pond 100 m long whose far half is 1 m lower, below a weir, then a river that falls 4 m in 200 m."""
    from pipeline.landscape.osm import Osm

    corners = {1: (0, 40), 2: (100, 40), 3: (100, 60), 4: (0, 60), 5: (50, 42), 6: (50, 58), 7: (300, 40), 8: (300, 60)}
    ways = [([1, 2, 3, 4, 1], {"natural": "water"}), ([5, 6], {"waterway": "weir"}), ([2, 7, 8, 3, 2], {"natural": "water"})]
    path = tmp_path / "osm.json"
    nodes = [{"type": "node", "id": n, "lon": x, "lat": y} for n, (x, y) in corners.items()]
    path.write_text(
        json.dumps({"elements": nodes + [{"type": "way", "id": i, "nodes": n, "tags": t} for i, (n, t) in enumerate(ways, 1)]})
    )
    grid = SimpleNamespace(to_grid=lambda points: np.array(points, float))
    x = np.arange(320) + 0.5
    ground = np.tile(np.select([x < 50, x < 100], [10, 9], 9 - (x - 100) / 50), (100, 1))
    job = SimpleNamespace(settings={"water": ["w1", "w3"]}, extent=(0, 0, 320, 100), origin=np.zeros(2))
    return job, Osm(path, grid), ground


def test_a_weir_parts_the_water_and_a_river_falls(tmp_path):
    from pipeline.landscape.features import _water

    drawn = _water(*_river(tmp_path))
    x, z = np.array(drawn["v"])[::2], np.array(drawn["z"])
    assert len(x) == len(z) and max(drawn["i"]) == len(x) - 1
    count = 8  # the corners of the two halves of the pond, which are flat
    assert set(z[:count][x[:count] < 50]) == {10} and set(z[:count][x[:count] > 50]) == {9}
    along, height = x[count:], z[count:]
    assert np.ptp(height) > 3.3
    assert np.abs(height - (9 - (along - 100) / 50)).max() < 0.4


def test_water_can_reach_under_its_banks(tmp_path):
    from pipeline.landscape.features import _water

    job, osm, ground = _river(tmp_path)
    job.settings["water_reach"] = 5
    drawn = _water(job, osm, ground)
    x, y, z = np.array(drawn["v"])[::2], np.array(drawn["v"])[1::2], np.array(drawn["z"])
    assert y.min() == 35 and y.max() == 65  # it was 40 to 60
    assert z[x < 49].max() == z[x < 49].min() == 10  # and what is above the weir stays above it
    assert z[(x > 50) & (x < 95)].max() == 9


def test_a_place_can_say_that_its_river_is_brown(tmp_path):
    from pipeline.landscape.features import _water

    job, osm, ground = _river(tmp_path)
    assert "colour" not in _water(job, osm, ground)
    job.settings["water_colour"] = "#42351f"
    assert _water(job, osm, ground)["colour"] == "#42351f"


def test_rivers_go_on_past_the_edge(tmp_path):
    from pipeline.landscape.beyond import water

    job, osm, _ = _river(tmp_path)
    (tmp_path / "rivers.json").write_bytes((tmp_path / "osm.json").read_bytes())
    job.grid, job.downloads = SimpleNamespace(to_grid=lambda points: np.array(points, float)), tmp_path
    job.extent = (-100, 0, 200, 100)  # which the river runs on from, as far as 300
    (river,) = [shape for shape in water(job, osm) if max(shape[0][::2]) > 200]
    assert max(river[0][::2]) == 300 and min(river[0][::2]) == 0  # with all of what is drawn inside
    job.settings["water"] = "w1"  # a pond that doesn't reach the edge
    assert water(job, osm) == []
    job.settings.update(water=["w1", "w3"], sea=1)
    assert water(job, osm) == []


def test_the_thames_is_one_colour():
    places = [json.loads(path.read_text()) for path in PLACES.glob("*/place.json")]
    thames = {"r28934", "r318374", "r70347", "r18100494", "r308126", "r2110237"}
    drawn = [place for place in places if thames & {each for each in place.get("water", []) if isinstance(each, str)}]
    assert len(drawn) >= 7 and {place.get("water_colour") for place in drawn} == {"#46555d"}


def test_water_can_be_one_id_or_a_list(tmp_path):
    job, osm, _ = _river(tmp_path)
    assert [round(shape.area) for shape in osm.drawn_water({"water": "w1"}, job.extent)] == [2000]
    assert [round(shape.area) for shape in osm.drawn_water({"water": ["w1", "w3"]}, (0, 0, 150, 100))] == [2000, 1000]
    assert osm.drawn_water({}, job.extent) == []


def test_water_that_is_only_a_line_has_a_width(tmp_path):
    job, osm, _ = _river(tmp_path)
    osm.ways["w9"], osm.tags["w9"] = osm.ways["w1"][:2], {"waterway": "river"}
    length = LineString(osm.line("w9")).length
    line = {"osm": "w9", "width": 4}
    (alone,) = osm.drawn_water({"water": [line]}, (-1000, -1000, 1000, 1000))
    assert abs(alone.area - (4 * length + 4 * np.pi)) < 0.5
    pond, beside = osm.drawn_water({"water": [line, "w1"]}, (-1000, -1000, 1000, 1000))
    given = {"water": ["w1", {"osm": "w3", "level": 25.2}]}
    assert [level for _, level in osm.water_levels(given, (0, 0, 150, 100))] == [None, 25.2]
    assert pond.area == 2000 and pond.intersection(beside).area < 1e-6 and beside.area < alone.area


def test_a_lake_goes_on_under_a_pier_that_its_shore_is_drawn_round(tmp_path):
    from pipeline.landscape.osm import Osm

    shore = [(0, 0), (49, 0), (49, 20), (52, 20), (52, 0), (100, 0), (100, 60), (0, 60)]
    points = [*shore, (50.5, -5), (50.5, 20)]
    nodes = [{"type": "node", "id": n, "lon": x, "lat": y} for n, (x, y) in enumerate(points)]
    lake = {"type": "way", "id": 1, "nodes": [*range(8), 0], "tags": {"natural": "water"}}
    pier = {"type": "way", "id": 2, "nodes": [8, 9], "tags": {"man_made": "pier"}}
    path = tmp_path / "osm.json"
    path.write_text(json.dumps({"elements": [*nodes, lake, pier]}))
    osm = Osm(path, SimpleNamespace(to_grid=lambda points: np.array(points, float)))
    (found,) = osm.drawn_water({"water": ["w1"]}, (-10, -10, 110, 110))
    assert osm.area("w1").area == 5940 and 5999 < found.area < 6012  # and hardly any of the land
    assert found.equals(osm.water()["w1"])


def test_shade_falls_away_from_the_sun():
    from pipeline.landscape.tiles import SHADY, skyline

    ground = np.zeros((40, 40), "f4")
    ground[20:24] = 60  # a ridge from west to east, with the sun over the south of it
    up = skyline(ground, 10)
    assert up[17, 20] > SHADY[1] and up[2, 20] < SHADY[1], "it shades the ground close to it on the north"
    assert (up[26:] < 1).all(), "and none on the south"


@pytest.fixture
def coast():
    """A hill that falls to the sea in a cliff, as we have it and as it is from space, 1 km by 1 km."""
    from pipeline.landscape import jumps

    from_west, down = np.arange(500) * 2.0 + 1, np.arange(500)[:, None]
    ground = np.where(from_west < 600 + 15 * np.sin(down / 9), 80 + from_west / 50, -1).astype("f4")
    space = np.zeros((350, 350), "f4")
    space[:, :176], space[:, 176] = 85, 40
    return jumps, ground, space


def test_a_real_cliff_is_not_a_jump(coast):
    jumps, ground, space = coast
    assert jumps.find(ground, space, (0, 0, 1000, 1000)) == []


def test_a_wall_of_sea_is_found(coast):
    jumps, ground, space = coast
    ground[300:, 400:] = 93  # as in the Mournes, where the sea took the height of a hillside
    found = {what: (metres, at) for what, metres, at in jumps.find(ground, space, (0, 0, 1000, 1000))}
    metres, (x, y) = found["The sea is too high"]
    assert metres == 93 and x > 800 and y < 400
    assert "There is a wall that can't be seen from space" in found


def test_a_sharp_summit_that_is_blunt_from_space_is_not_a_jump(coast):
    jumps, _, _ = coast
    ground, space = np.full((500, 500), 500, "f4"), np.full((350, 350), 500, "f4")
    space[170:180, 170:173], ground[:, :150] = 200, 200  # a valley beside the summit
    for higher, wrong in ((45, False), (70, True)):  # a climb of 300 m allows 60
        ground[200:300, 150:200] = 500 + higher
        found = [what for what, _, _ in jumps.find(ground, space, (0, 0, 1000, 1000))]
        assert ("The ground is higher than it is from space" in found) == wrong


def test_a_pit_and_a_step_between_two_files_are_found(coast):
    jumps, ground, space = coast
    pit = ground.copy()
    pit[100:200, 100:200] -= 60
    assert "The ground is lower than it is from space" in [what for what, _, _ in jumps.find(pit, space, (0, 0, 1000, 1000))]
    ground[250:, :300] += 2
    [(what, metres, (x, y))] = jumps.find(ground, space, (0, 0, 1000, 1000))
    assert "straight step" in what and metres == pytest.approx(2) and y == 500


def test_a_landscape_with_a_jump_is_not_made_unless_somebody_says_why(coast, monkeypatch):
    from pipeline.landscape import tiles

    jumps = coast[0]
    job = SimpleNamespace(place=Place(PLACES / "clumber-park"), out=Path(), settings={})
    monkeypatch.setattr(jumps, "read", lambda _: None)
    monkeypatch.setattr(jumps, "no_sea", lambda *_: [])
    monkeypatch.setattr(jumps, "find", lambda *_: [("The sea is too high", 93.2, (462000, 374000))])
    with pytest.raises(Problem, match=r"The sea is too high: 93 m, near 53\.\d+, -1\.\d+"):
        tiles._no_jumps(job)
    job.settings["jumps"] = "A sea stack, in commons-1"
    tiles._no_jumps(job)


def test_a_place_on_the_coast_has_to_have_a_sea(coast):
    jumps, _, space = coast
    place = SimpleNamespace(settings={"extent": [0, 0, 1000, 1000]})
    assert "place.json has no `sea`" in jumps.no_sea(place, space)[0], "as in the Mournes, where it looked like a carpet"
    place.settings["sea"] = -0.3
    assert jumps.no_sea(place, space) == []
    del place.settings["sea"]
    space[:] = 85
    assert jumps.no_sea(place, space) == []


def test_the_pictures_of_a_place_take_in_its_edges_and_its_coast(coast):
    from pipeline.around import views

    jumps, ground, space = coast
    place, extent = Place(PLACES / "clumber-park"), (460000, 373000, 461000, 374000)
    groups = views(place, ground, space, extent)
    assert [len(groups[name]) for name in ("above", "edges", "outwards")] == [4, 4, 4]
    assert len(groups["coast from the sea"]) == len(groups["coast from the land"]) == 4
    for (_, shot), _ in zip(groups["coast from the sea"], range(4)):
        assert place.grid.to_grid(shot["eye"])[0] > place.grid.to_grid(shot["at"][:2])[0]  # the sea is to the east
    for _, shot in groups["coast from the land"]:
        east, north = place.grid.to_grid(shot["at"][:2])
        assert abs(east - 460600) < 25, "at the foot of the cliff, though space knows it only to 100 metres"
    ground[:] = 90  # a wall of sea, which has no shore
    assert len(views(place, ground, space, extent)["coast from the land"]) == 4
    space[:] = 85
    assert "coast from the sea" not in views(place, ground, space, extent)


def test_a_flat_place_has_no_pictures_of_its_steepest_ground(coast):
    from pipeline.around import views

    _, ground, space = coast
    place, extent = Place(PLACES / "clumber-park"), (460000, 373000, 461000, 374000)
    assert views(place, ground, space, extent)["steepest"]
    ground[:] = space[:] = 2
    assert list(views(place, ground, space, extent)) == ["above", "edges", "outwards"], "an empty sheet can't be made"


def test_dark_woods_and_water_are_not_taken_for_the_edge_of_a_satellite_scene():
    from pipeline.landscape.tiles import covered

    spring = np.full((3, 200, 200), 500.0)
    spring[0, 60:100, 100:140] = 0  # a wood without any red
    spring[:, 140:143, 140:143] = 0  # a few black pixels in a lake
    summer = np.full((3, 200, 200), 500.0)
    summer[:, :, :40] = 0  # beyond the scene
    seen = np.minimum(covered(spring), covered(summer))
    assert seen[80, 120] == seen[141, 141] == pytest.approx(1)
    assert seen[100, 10] == pytest.approx(0, abs=1e-3)


def test_a_core_without_trees_is_left_as_it_is():
    from pipeline.landscape import ground

    none = {name: np.zeros(0) for name in ("x", "y", "kind")} | {"kinds": np.array([], str)}
    job = SimpleNamespace(
        place=SimpleNamespace(library=SimpleNamespace(plants={})), settings={"sun": {"azimuth": 180, "altitude": 40}}
    )
    picture, flat = np.full((3, 8, 8), 0.4, "f4"), np.zeros((8, 8), "f4")
    assert ground._crowns(job, picture, flat, flat + 3, flat, none, (0, 0, 4, 4), 0.5) is picture


def test_a_wood_that_the_survey_misses_keeps_off_roads_and_mapped_trees(tmp_path):
    pytest.importorskip("scipy")
    from pipeline.geo import BRITISH
    from pipeline.landscape import woods
    from pipeline.landscape.osm import Osm

    ring = [(190020, 780020), (190180, 780020), (190180, 780080), (190020, 780080), (190020, 780020)]
    tags = {"spacing": 5, "plants": [{"plant": "silver-birch", "height": 8, "share": 3}, {"plant": "scots-pine", "height": 12}]}
    outline = {"type": "Polygon", "coordinates": [BRITISH.to_lonlat(ring)]}
    wood = {"type": "Feature", "id": "a-wood", "geometry": outline, "properties": tags}
    ends = BRITISH.to_lonlat([(190100, 780000), (190100, 780100)])
    road = [{"type": "node", "id": i, "lon": lon, "lat": lat} for i, (lon, lat) in enumerate(ends)]
    way = {"type": "way", "id": 1, "nodes": [0, 1], "tags": {"highway": "path"}}
    (tmp_path / "osm.json").write_text(json.dumps({"elements": [*road, way]}))
    place = SimpleNamespace(woods=[wood], library=SimpleNamespace(plants={}))
    job = SimpleNamespace(place=place, grid=BRITISH, extent=(190000, 780000, 190200, 780100))
    canopy, closed = np.full((100, 200), 0.3), np.zeros((100, 200), bool)
    canopy[:, 150:], closed[:, :50] = 9, True  # trees that the survey has, and a building

    def trees():
        return woods.planted(job, Osm(tmp_path / "osm.json", BRITISH), closed, canopy)

    kind, x, y, height, _ = (np.array(column) for column in zip(*trees()))
    assert trees() == trees()
    assert 150 < len(x) < 260  # 100 by 60 metres, 5 metres apart, without the road
    assert x.min() >= 190050 and x.max() < 190150 and y.min() >= 780020 and y.max() <= 780080
    assert np.abs(x - 190100).min() > 1.4
    assert 2 < (kind == "silver-birch").sum() / (kind == "scots-pine").sum() < 5
    assert 6 <= height.min() and height.max() <= 14.4

    # A wood that fills gaps adds trees only among the leaves, away from the crowns that are drawn, as high as was measured
    tags["fills_gaps"] = True
    crowns = np.zeros((100, 200), bool)
    crowns[:, 170:] = True
    _, x, _, height, _ = (
        np.array(column) for column in zip(*woods.planted(job, Osm(tmp_path / "osm.json", BRITISH), closed, canopy, crowns))
    )
    assert x.min() >= 190150 and x.max() < 190170
    assert np.allclose(height, 9)


@pytest.mark.parametrize(
    "edit, words",
    [
        (lambda f: None, ""),
        (lambda f: f["evidence"].pop("plants"), "needs to say how 'plants' is known"),
        (lambda f: f["evidence"]["outline"].update(sources=["a-book"]), "source 'a-book' isn't in this place's datapackage.json"),
        (lambda f: f.update(how="Traced from Google Earth."), "mentions 'Google', which is copyright"),
        (lambda f: f["features"].append(f["features"][0]), "two woods have the id 'a-wood'"),
        (lambda f: f["features"][0]["properties"]["plants"][0].update(plant="silver-brich"), "silver-birch"),
        (
            lambda f: [point.reverse() for point in f["features"][0]["geometry"]["coordinates"][0]],
            "Longitude comes before latitude",
        ),
    ],
)
def test_mistakes_in_woods(tmp_path, edit, words):
    place = Place(PLACES / "clumber-park")
    west, south, *_ = place.settings["extent"]
    ring = [(west + x, south + y) for x, y in ((500, 500), (600, 500), (600, 600), (500, 500))]
    tags = {"spacing": 5, "plants": [{"plant": "silver-birch", "height": 8}]}
    outline = {"type": "Polygon", "coordinates": [place.grid.to_lonlat(ring)]}
    content = {
        "evidence": {name: {"basis": "guess"} for name in ("outline", "heights", "plants")},
        "features": [{"type": "Feature", "id": "a-wood", "geometry": outline, "properties": tags}],
    }
    edit(content)
    (tmp_path / "woods.geojson").write_text(json.dumps(content))
    same = {name: getattr(place, name) for name in ("package", "library", "settings", "grid")}
    pretend = SimpleNamespace(folder=tmp_path, woods=content["features"], **same)
    report = Report()
    check_woods(pretend, report)
    assert words in "\n".join(report.problems) if words else not report.problems


def test_rock_shows_on_a_steep_rough_hillside_and_not_on_level_ground_or_roads():
    pytest.importorskip("scipy")
    from pipeline.landscape import ground

    height = np.tile(np.maximum(np.arange(200) - 100, 0) * 0.9, (120, 1)).astype("f4")  # level, and then 42 degrees
    green, none = np.full((3, 120, 200), 0.4, "f4"), np.zeros((120, 200), "f4")
    green[0] = 0.3
    road = none.copy()
    road[50:60] = 1
    painted, lumps = ground.rough(green, height, none, none, "schist", road, none, 1)
    redder = painted[0] / painted[1] > 0.9
    assert redder[:50, 130:].mean() > 0.4 and lumps[:50, 130:].std() > 5 * lumps[:50, :80].std()
    assert lumps[:, :80].max() < 0.3 and painted[:, 52:58] == pytest.approx(green[:, 52:58])


def test_fainter_heather_keeps_the_rock_and_the_relief():
    pytest.importorskip("scipy")
    from pipeline.landscape import ground

    height = np.tile(np.maximum(np.arange(200) - 100, 0), (120, 1)).astype("f4")
    green, none = np.full((3, 120, 200), 0.4, "f4"), np.zeros_like(height)
    green[0] = 0.3
    args = green, height, none, none, "basalt", none, none, 1
    usual, relief = ground.rough(*args)
    faint, lumps = ground.rough(*args, grass_patches=0.2)
    plain, _ = ground.rough(*args, grass_patches=0)
    assert plain[:, :, :80] == pytest.approx(green[:, :, :80])
    assert 0 < faint[1, :, :80].std() < usual[1, :, :80].std()
    assert plain[0, :, 130:].std() > 0.01
    assert np.array_equal(lumps, relief)


def test_a_rocky_shore_on_a_rough_hillside_keeps_its_colour():
    pytest.importorskip("scipy")
    from pipeline.landscape import ground

    height = np.tile(np.arange(200) * 0.05, (120, 1)).astype("f4")  # about 3 degrees
    picture, none = np.full((3, 120, 200), 0.4, "f4"), np.zeros((120, 200), "f4")
    picture[0], picture[:, :, :100] = 0.3, 0.2  # grey rock beside green grass
    shore = none.copy()
    shore[:, :100] = 1
    painted, lumps = ground.rough(picture, height, none, none, "basalt", none, shore, 1)
    assert painted[0, :, :90] / painted[1, :, :90] == pytest.approx(1)
    assert lumps[:, :90].std() > 3 * lumps[:, 110:].std()


def test_the_seasons_of_a_town_are_not_read_from_its_roofs_and_shadows():
    pytest.importorskip("scipy")
    from pipeline.landscape.ground import town

    built = np.zeros((1000, 1000), bool)
    built[300:320, 300:320] = True  # one farm on its own is still in the country
    assert town(built).max() == 0
    built[600:, 600:] = np.indices((400, 400)).sum(0) // 20 % 2 == 0  # half of the land there is under buildings
    assert town(built)[80, 80] == 1 and town(built)[30, 30] == 0


def test_a_dock_is_flat_and_deep_right_up_to_its_walls(tmp_path):
    from pipeline.landscape.features import _water

    job, osm, ground = _river(tmp_path)
    osm.tags["w3"]["tidal"] = "yes"
    drawn = _water(job, osm, ground)
    x, z = np.array(drawn["v"])[::2], np.array(drawn["z"])
    assert len(set(z[x > 100])) == 1  # the river that fell in the test above


def test_the_ground_has_a_step_at_a_retaining_wall():
    from shapely.geometry import LineString

    from pipeline.landscape.tiles import stepped

    across = np.arange(20) * 2 + 1.0
    bank = np.tile(5 + 4 * ((across - 17) / 6).clip(0, 1), (20, 1)).astype("f4")  # from 5 m up to 9 m, within 3 m of x = 20
    sharp = stepped(bank, [LineString([(20, 0), (20, 40)])], (0, 0, 40, 40), 2)
    assert np.allclose(sharp[:, across < 20], 5) and np.allclose(sharp[:, across > 20], bank[:, across > 20])
    low = stepped(bank * 0.1, [LineString([(20, 0), (20, 40)])], (0, 0, 40, 40), 2)
    assert np.allclose(low, bank * 0.1)  # a kerb is left as it is


def test_a_tidal_river_can_be_drawn_at_another_height_than_the_survey_found(tmp_path):
    from pipeline.landscape.features import _water

    job, osm, ground = _river(tmp_path)
    job.settings["tide"] = -1.5
    assert -1.5 not in _water(job, osm, ground)["z"]
    osm.tags["w3"]["tidal"] = "yes"
    assert -1.5 in _water(job, osm, ground)["z"]


def test_a_passage_through_a_building_is_level_with_the_street_at_both_ends():
    from shapely.geometry import LineString

    from pipeline.landscape.tiles import through

    ground = np.full((20, 20), 5.0, "f4")
    ground[8:12] = 9  # what a survey made up under a building, with a street at 5 m on both sides
    cleared = through(ground, [LineString([(21, 24), (21, 16)])], (0, 0, 40, 40), 2)
    assert np.allclose(cleared[:, 10], 5) and np.allclose(cleared[8:12, 3], 9)


def test_an_old_oak_that_stands_alone_is_as_wide_as_the_survey_says():
    trees = pytest.importorskip("pipeline.landscape.trees")
    up, across = np.mgrid[-30:31, -30:31]
    canopy = np.where(np.hypot(up, across) <= 12, 20.0, 0)
    canopy[30, 30] = 21
    assert trees._spread(canopy, np.array([30]), np.array([30]), np.array([21.0])) == pytest.approx(12, abs=0.2)


def test_only_a_tree_that_could_grow_broad_is_drawn_broad():
    trees = pytest.importorskip("pipeline.landscape.trees")
    spread, height = np.array([13.0, 13, 13, 5]), np.array([25.0, 25, 5, 5])
    spruce = np.array([False, True, False, False])
    assert trees._believable(spread, height, spruce).tolist() == [13, 8.5, 8.5, 5]


def test_no_plants(tmp_path, monkeypatch):
    """A bare headland has no first plant to start a run."""
    from pipeline.landscape import features

    empty = np.array([])
    np.savez(tmp_path / "trees.npz", kinds=np.array([], str), kind=np.array([], int), x=empty, y=empty,
             height=empty, spread=empty, known=empty)
    np.savez(tmp_path / "laser-core.npz", brightness=empty)
    place = SimpleNamespace(library=SimpleNamespace(plants={}))
    job = SimpleNamespace(work=tmp_path, place=place, settings={}, extent=(0, 0, 800, 800), origin=(400, 400))
    monkeypatch.setattr(features.gardens, "of", lambda place: [])
    packed = features._plants(job, SimpleNamespace(drawn_water=lambda *args, **kwargs: []), empty)
    assert packed["n"] == packed["nruns"] == 0
    assert packed["runs"] == ""
