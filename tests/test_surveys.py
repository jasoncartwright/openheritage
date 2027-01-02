"""Laser surveys outside England: finding them, putting them together, and doing without one."""

import json
import zipfile
from types import SimpleNamespace

import numpy as np
import pytest

from pipeline.geo import BRITISH, IRISH
from pipeline.landscape import contours, fetch, heights, laser, openstreetmap, rivers, scotland, web
from pipeline.landscape.grids import shape_of
from pipeline.landscape.heights import Survey, write_tif
from pipeline.place import ROOT

BOX = (325000, 572000, 325200, 572100)


def job(tmp_path, **more):
    about = {"extent": BOX, "core": BOX, "grid": BRITISH, "downloads": tmp_path, "work": tmp_path, "settings": {}}
    return SimpleNamespace(**{**about, **more})


def sheet(corner, cell, rows, *, none=-9999, middle=False):
    """An ASCII grid, as text. `middle` is whether it says where the middle of the first cell is, and not its corner."""
    rows = np.asarray(rows)
    x, y = (at + cell / 2 * middle for at in corner)
    kind = "center" if middle else "corner"
    head = f"ncols {rows.shape[1]}\nnrows {rows.shape[0]}\nxll{kind} {x}\nyll{kind} {y}\ncellsize {cell}\nNODATA_value {none}\n"
    return head + "\n".join(" ".join(map(str, row)) for row in rows)


@pytest.mark.parametrize(
    "at, large, small",
    [
        ((325021, 572116), "NY27", "NY2572"),
        ((121298, 933027), "NB23", "NB2133"),
        ((445730, 1123660), "HU42", "HU4523"),
        ((278374, 377459), "SH77", "SH7877"),
    ],
)
def test_a_square_has_the_name_that_maps_give_it(at, large, small):
    assert (heights.square(*at), heights.square(*at, 1000)) == (large, small)
    for name, size in ((large, 10_000), (small, 1000)):
        west, south, east, north = scotland.box_of(scotland.SHEET.match(f"{name}_50CM_DTM.tif"))
        assert (east - west, north - south) == (size, size)
        assert west <= at[0] < east and south <= at[1] < north


def test_a_quarter_of_a_square_is_five_kilometres_across():
    assert scotland.box_of(scotland.SHEET.match("NS88NE_50CM_DTM_PHASE5.tif")) == (285000, 685000, 290000, 690000)


def test_scottish_sheets_of_every_size_are_found(monkeypatch, tmp_path):
    kept = [
        "phase-3/dtm/27700/gridded/NY27SE_50CM_DTM_PHASE3.tif",
        "phase-3/dsm/27700/gridded/NY27SE_50CM_DSM_PHASE3.tif",
        "phase-3/dsm/27700/gridded/NY27NE_50CM_DSM_PHASE3.tif",  # too far away
        "national-lidar-programme/dtm/27700/gridded/NY2572_50cm_DTM_ScotlandNationalLiDAR.tif",
        "national-lidar-programme/dsm/27700/gridded/NY2572_50cm_DSM_ScotlandNationalLiDAR.tif",
        "national-lidar-programme/laz/27700/gridded/NY2572_10PPM_LAZ_ScotlandNationalLiDAR.laz",
        "phase-1/dtm/27700/gridded/NY27_1M_DTM_PHASE1.tif",  # its surface is missing
    ]

    def bucket(address):
        start = web.urllib.parse.parse_qs(address.split("?")[1])["prefix"][0]
        keys = "".join(f"<Contents><Key>lidar/{key}</Key></Contents>" for key in kept if f"lidar/{key}".startswith(start))
        return f'<ListBucketResult xmlns="http://s3.amazonaws.com/doc/2006-03-01/">{keys}</ListBucketResult>'

    monkeypatch.setattr(scotland, "ask", bucket)
    national, phase = scotland.surveys(job(tmp_path))
    assert (national.name, phase.name) == ("national-2026", "phase-3")
    assert len(national.points) == 1 and not phase.points
    assert len(phase.surface) == 1


def test_no_survey_that_forbids_commercial_use_is_read():
    folders = [folder for _, heights_, points, _ in scotland.SURVEYS for folder in (heights_, points) if folder]
    # Historic Environment Scotland's others are under the Non-Commercial Government Licence
    allowed = ("hes/hes-2016/{}", "hes/hes-2017/{}", "hes/hes-2017sp3/{}", "hes/hes-2017sp3/laz")
    assert not [folder for folder in folders if folder.startswith("hes") and folder not in allowed]
    assert "phase-2/laz" not in folders


@pytest.fixture
def surveys(tmp_path):
    """One survey of the west half of the place, and an older one, 1 metre higher, of all but the last 60 metres."""

    def made(name, height, until):
        grid = np.full((1, 100, 200), height, "f4")
        grid[:, :, until:] = heights.EMPTY
        files = []
        for kind, more in (("ground", 0), ("surface", 5)):
            files.append(tmp_path / f"{name}-{kind}.tif")
            write_tif(files[-1], BRITISH.crs, BOX, 1, np.where(grid == heights.EMPTY, grid, grid + more))
        return Survey(name, [files[0]], [files[1]])

    return [made("new", 10, 100), made("old", 11, 140), made("empty", 0, 0)]


def test_a_tile_with_no_grid_written_in_it_is_on_the_same_one_as_the_others(tmp_path):
    west, south, east, north = BOX
    files = [tmp_path / "a.tif", tmp_path / "b.tif"]
    write_tif(files[0], None, (west, south, west + 100, north), 1, np.full((1, 100, 100), 10, "f4"))
    write_tif(files[1], BRITISH.crs, (west + 100, south, east, north), 1, np.full((1, 100, 100), 20, "f4"))
    assert heights.mosaic(files, BOX, 1)[50, [0, 50, 99, 100, 199]] == pytest.approx([10, 10, 10, 20, 20])


def test_the_best_survey_wins_and_the_map_fills_what_is_left(tmp_path, surveys, capsys):
    place = job(tmp_path)
    flat = lambda box, size: np.full(heights.shape_of(box, size), 20.0)
    heights.fetch(place, lambda _: surveys, lambda _: flat, fine=True)
    ground, surface = (heights.mosaic([tmp_path / "laser" / kind / "surveys.tif"], BOX, 1)[50] for kind in ("ground", "surface"))
    assert (ground[50], ground[120]) == (10, 11)
    assert (surface - ground)[[50, 120, 199]] == pytest.approx([5, 5, 0])
    assert np.abs(np.diff(ground[138:])).max() < 0.5  # no step where the map takes over
    assert ground[199] > 18
    said = capsys.readouterr().out
    assert "new covers 50%" in said and "old covers 20%" in said and "empty" not in said
    assert "No laser survey covers 30% of the core" in said
    assert (tmp_path / "laser/fine-ground/surveys.tif").exists()


def test_the_map_is_not_asked_for_when_the_surveys_cover_everything(tmp_path, surveys):
    place = job(tmp_path, extent=(*BOX[:2], BOX[0] + 100, BOX[3]), core=(*BOX[:2], BOX[0] + 100, BOX[3]))
    heights.fetch(place, lambda _: surveys, None, fine=False)
    heights.fetch(place, None, None, fine=False)  # nor is anything, once it is here


def test_a_place_with_no_survey_gets_the_shape_of_the_land(tmp_path):
    place = job(tmp_path)
    slope = lambda box, size: np.tile(np.linspace(0, 9, round((box[2] - box[0]) / size)), (round((box[3] - box[1]) / size), 1))
    heights.fetch(place, lambda _: [], lambda _: slope, fine=True)
    laser.run(place)
    for name in ("laser.npz", "laser-core.npz"):
        found = np.load(tmp_path / name)
        assert not found["canopy"].any() and np.isnan(found["brightness"]).all()
        assert found["ground"][:, -1] == pytest.approx(9, abs=0.1)


def test_out_at_sea_the_ground_stays_level():
    ground = np.full((40, 400), np.nan)
    ground[:, :100] = np.linspace(30, -2, 100)
    ground[:, 90:120] = -2
    found = heights.patched(ground, np.full(ground.shape, np.nan), 1)
    assert found[:, 150:] == pytest.approx(-2)


def test_terrain_is_read_from_the_squares_that_are_needed(tmp_path, monkeypatch, on_the_web, zipped):
    rows = np.tile(np.arange(200) * 0.5, (200, 1))  # half a metre up in every 50 metres east
    small = zipped({"NY27.asc": sheet((320000, 570000), 50, rows), "NY27.gml": "<gml/>"})
    monkeypatch.setattr(
        heights, "TERRAIN", on_the_web("all.zip", zipped({"data/ny/ny27_X.zip": small, "data/ny/ny99_X.zip": b""}))
    )
    monkeypatch.setattr(heights, "radar", lambda job: lambda box, size: np.zeros(shape_of(box, size)))
    found = heights.britain(job(tmp_path))(BOX, 1)
    assert np.diff(found, axis=1) == pytest.approx(0.01, abs=0.001)
    assert found[0, 0] == pytest.approx(50, abs=0.5)


def test_radar_adds_knolls_only_where_a_hill_is_steep():
    def east(box, size):
        rows, columns = shape_of(box, size)
        return np.tile(box[0] + (np.arange(columns) + 0.5) * size, (rows, 1))

    def smooth(box, size):
        return np.maximum(east(box, size), 0)  # flat in the west, and as steep as it is far in the east

    def radar(box, size):
        return smooth(box, size) + 5 * np.sin(east(box, size) / 4)

    more = heights.craggy(smooth, radar, (-600, 0, 600, 400))((-600, 0, 600, 400), 10) - smooth((-600, 0, 600, 400), 10)
    assert np.abs(more[:, :50]).max() < 0.1  # the noise of radar is left out where it is level
    assert 1 < np.abs(more[:, 70:]).max() <= heights.KNOLL


def contour(kind, where, height):
    """One contour or spot height, as Ordnance Survey writes it."""
    return (
        f'<os:member><os:X><os:geometry><gml:{kind} srsName="x">{where}</gml:{kind}></os:geometry>\n'
        f'<os:propertyValue uom="m">{height}</os:propertyValue></os:X></os:member>'
    )


def test_contours_bring_back_a_ridge_that_the_map_of_heights_rounds_off(tmp_path, monkeypatch, on_the_web, zipped):
    place = job(tmp_path, extent=(325000, 572000, 326000, 573000), settings={"contours": True})
    flat = zipped({"NY27.asc": sheet((320000, 570000), 50, np.full((200, 200), 100))})
    monkeypatch.setattr(heights, "TERRAIN", on_the_web("all.zip", zipped({"data/ny/ny27_X.zip": flat})))
    # A ridge from south to north that rises a metre in every two, to 200 metres with a summit a little higher
    lines = [
        contour("posList", f"{325500 + side * (400 - 2 * up)} 571000 {325500 + side * (400 - 2 * up)} 574000", up)
        for up in range(0, 200, 10)
        for side in (-1, 1)
    ]
    gml = zipped({"NY27.gml": "".join([*lines, contour("pos", "325500 572500", 203)])})
    monkeypatch.setattr(contours, "ADDRESS", on_the_web("lines.zip", zipped({"data/ny/ny27_OST50CONT_1.zip": gml})))
    steep = lambda box, size: np.tile(  # the other map has the ridge too, blurred and 60 metres too low
        140 - 0.3 * np.abs(box[0] + (np.arange(shape_of(box, size)[1]) + 0.5) * size - 325500), (shape_of(box, size)[0], 1)
    )
    monkeypatch.setattr(heights, "craggy", lambda *_: steep)
    monkeypatch.setattr(heights, "radar", lambda job: None)
    found = heights.britain(place)((325200, 572300, 325800, 572700), 2)
    across = 325200 + (np.arange(300) + 0.5) * 2
    side = np.abs(across - 325500) > 30
    assert found[100, side] == pytest.approx(200 - np.abs(across[side] - 325500) / 2, abs=3)
    assert found.max() == pytest.approx(203, abs=1.5)


def test_contours_leave_gentle_ground_as_the_other_map_has_it():
    other = np.full((60, 60), 105.0)  # between two contours, which say nothing about it
    edge = np.column_stack([np.arange(5, 595, 4), np.full(148, 300), np.full(148, 110)])
    found = contours.surface(edge, other, (0, 0, 600, 600))
    assert found[30, 5:55] == pytest.approx(110, abs=1.5)
    assert np.abs(found[:15] - 105).max() < 0.5


def test_part_of_a_zip_is_read_without_the_rest(on_the_web, zipped):
    text = "\n".join(map(str, range(50_000)))
    archive = web.FarZip(on_the_web("big.zip", zipped({"a/first.txt": "x" * 99, "a/second.txt": text})))
    assert list(archive) == ["a/first.txt", "a/second.txt"]
    assert archive.start("a/second.txt").startswith(b"0\n1\n2") and len(archive.start("a/second.txt")) < len(text)
    assert archive.read("a/second.txt").decode() == text


@pytest.fixture
def river(monkeypatch, on_the_web, zipped):
    """Two tiles of a river survey in millimetres, one of them in a zip of its own, and one a long way off."""
    x, y = 222000, 346000
    level, far = np.full((60, 60), 45_000), np.full((60, 60), 99_000)
    files = {
        "R_05_03_2012/DTM_1m/V1.asc": sheet((x, y), 1, level),
        "R_05_03_2012/DTM_1m/V2.asc": sheet((x + 60, y), 1, level + 1000, middle=True),
        "R_05_03_2012/DTM_1m/V3.asc": sheet((x + 5000, y), 1, far),
        "R_05_03_2012/DSM_1m/D1.asc": sheet((x, y), 1, level + 9000),
        "R_05_03_2012/DSM_1m/rest.zip": zipped({"D2.asc": sheet((x + 60, y), 1, level + 1000)}),
        "R_05_03_2012/DSM_PointCloud/d2_raw.xyz": "1 2 3",
    }
    monkeypatch.setattr(rivers, "ADDRESS", on_the_web("R_05_03_2012.zip", zipped(files)).replace("R_05_03_2012", "{1}"))
    surveys = {"R_05_03_2012": flown(2012, (222, 346, 228, 347)), "Far_01_01_2009": flown(2009, (300, 400, 301, 401))}
    monkeypatch.setattr(rivers, "SURVEYS", surveys)
    return near_the_corner(x, y)


def flown(year, box):
    return "lpslidar", year, box, "northern-ireland-river-surveys"


def near_the_corner(x, y):
    """A box of 100 by 40 metres on the new Irish grid, 10 metres in from a corner on the old one."""
    old = rivers.Transformer.from_crs(IRISH.crs, rivers.OLD_GRID, always_xy=True)
    west, south = (round(at) for at in old.transform(x + 10, y + 10, direction="INVERSE"))
    return west, south, west + 100, south + 40


def test_a_river_survey_is_read_in_metres_and_without_a_seam(river):
    (found,) = rivers.surveys(SimpleNamespace(extent=river, grid=IRISH))
    ground, surface = found.read(river, 1)
    assert not np.isnan(ground).any()
    assert ground[20, 5] == pytest.approx(45) and ground[20, 95] == pytest.approx(46)
    assert (surface - ground)[20, [5, 95]] == pytest.approx([9, 0])


def test_the_ground_is_kept_where_the_file_of_the_surface_stops_part_way(tmp_path, monkeypatch, on_the_web, zipped):
    """Most of Ballyclare's do, and two are empty. Reading them used to fail."""
    x, y = 312000, 387000
    cut = sheet((x, y), 1, np.full((60, 130), 58.25))
    files = {
        "B/DTM_1M/J1287dtm.asc": sheet((x, y), 1, np.full((60, 130), 50)),
        "B/DSM_1M/J1287dsm.asc": cut[: len(cut) // 2],  # it is written from the north
        "B/DSM_1M/J1288dsm.asc": "",
    }
    monkeypatch.setattr(rivers, "ADDRESS", on_the_web("B.zip", zipped(files)).replace("B.zip", "{1}.zip"))
    monkeypatch.setattr(rivers, "SURVEYS", {"B": flown(2009, (311, 383, 335, 397))})
    monkeypatch.setattr(rivers, "BARE", {"B"})
    box = near_the_corner(x, y)
    found = rivers.surveys(SimpleNamespace(extent=box, grid=IRISH))
    assert [each.has_tops for each in found] == [True, False]
    whole, bare = (each.read(box, 1) for each in found)
    assert (whole[1] - whole[0])[2, 50] == pytest.approx(8.25) and np.isnan(whole[:, 38, 50]).all()
    assert not np.isnan(bare).any() and bare[1, 38, 50] == pytest.approx(50)


@pytest.mark.parametrize(
    "name, kind",
    [
        ("Navan/20cm DTM ESRI Grids/281000_344000.asc", "ground"),
        ("Tullaghoge/0.2m_DTM_ESRI_Grids/280750_373000.asc", "ground"),
        ("Bonamargy/20cm_DSM_ESRI_grids_ING/311750_440750.asc", "surface"),
        ("Bonamargy/20cm_DSM_ESRI_grids_ITM/711750_940750.asc", None),  # the same again, on the new grid
        ("Mount Stewart/0.5m DTM-DSM ESRI grids/Mount Stewart_0.5m_dsm.asc", "surface"),
        ("BelfastCityLidar_SouthEast_18032006/DSM_SouthEast/J3267_DEM.asc", "surface"),
        ("Lough Neagh South West_DTM_28042017/DTM/286356.asc", "ground"),
        ("Lough Neagh North East_DSM_28042017/LiDAR_DSM/306371.asc", "surface"),
        ("Bangor_04_04_2007/DSM_0_5m/J3878DSM.grd", "surface"),
        ("Ballymena_23_04_2009/Point_Clouds/DTM/dtm_D04_D09.zip", None),
        ("Clandeboye/20cm DTM ESRI Grids.zip", None),
    ],
)
def test_the_heights_are_found_however_a_survey_names_them(name, kind):
    assert [each for each, wanted in rivers.KINDS.items() if wanted.search(name)] == [kind] * (kind is not None)


def test_fine_heights_are_averaged_and_gaps_are_left_out():
    fine = np.arange(36.0).reshape(6, 6)
    fine[0, 0] = np.nan
    fine[4:, 4:] = np.nan
    heights_, cell = rivers.thinned(fine, 0.5, 1)
    assert cell == 1 and heights_.shape == (3, 3)
    assert heights_[0, 0] == pytest.approx((1 + 6 + 7) / 3) and np.isnan(heights_[2, 2])
    assert rivers.thinned(fine, 1, 1)[0] is fine


def test_every_survey_of_northern_ireland_says_who_to_credit():
    sources = {each["name"] for each in json.loads((ROOT / "data" / "sources.json").read_text(encoding="utf-8"))["sources"]}
    assert set(rivers.CREDITS) <= sources
    assert {source for _, _, _, source in rivers.SURVEYS.values()} == set(rivers.CREDITS)


@pytest.mark.parametrize("zipped", [False, True])
def test_brightness_comes_from_the_points_where_there_is_no_picture_of_it(tmp_path, zipped):
    """The points come as one file, or as a zip of several, as they do for the Isles of Scilly."""
    import laspy

    cloud = laspy.create(point_format=6, file_version="1.4")
    cloud.header.offsets, cloud.header.scales = [*BOX[:2], 0], [0.01] * 3
    x, y = (each.ravel() + 0.5 for each in np.meshgrid(np.arange(200), np.arange(100)))
    cloud.x, cloud.y, cloud.z = BOX[0] + x, BOX[1] + y, np.zeros(len(x))
    cloud.intensity, cloud.classification = np.where(x < 100, 300, 900), np.full(len(x), 2)
    cloud.return_number = cloud.number_of_returns = np.ones(len(x), "u1")
    folder = tmp_path / "laser"
    (folder / "points-0-national").mkdir(parents=True)
    path = folder / "points-0-national" / "NY2572.laz"
    if zipped:
        with zipfile.ZipFile(path.with_suffix(".zip"), "w") as archive:
            for name, half in (("west.laz", x < 100), ("east.laz", x >= 100)):
                part = laspy.LasData(cloud.header, cloud.points[half])
                part.write(tmp_path / name)
                archive.write(tmp_path / name, name)
    else:
        cloud.write(path)
    for kind in ("ground", "surface"):
        write_tif(folder / kind / "surveys.tif", BRITISH.crs, BOX, 1, np.zeros((1, 100, 200), "f4"))
    laser.run(job(tmp_path))
    found = np.load(tmp_path / "laser.npz")
    assert found["brightness"][50, [20, 180]].tolist() == [300, 900]
    assert found["through"][50, 100] == pytest.approx(1)


SQUARES = {
    "nodes": [(1, 0.5, 0.5, {}), (2, 1.5, 0.5, {}), (3, 1.6, 0.5, {"natural": "tree"}), (4, 1.7, 0.5, {}), (5, 0.6, 0.6, {})],
    "ways": [(1, [1, 2], {"highway": "path"}), (2, [2, 4], {})],
    "relations": [(1, [("w", 1, "")], {"type": "route"}), (2, [("w", 2, "")], {})],
}


def write_squares(path):
    osmium = pytest.importorskip("osmium")
    with osmium.SimpleWriter(path) as writer:
        for number, lon, lat, tags in SQUARES["nodes"]:
            writer.add_node(osmium.osm.mutable.Node(id=number, location=(lon, lat), tags=tags))
        for number, nodes, tags in SQUARES["ways"]:
            writer.add_way(osmium.osm.mutable.Way(id=number, nodes=nodes, tags=tags))
        for number, members, tags in SQUARES["relations"]:
            writer.add_relation(osmium.osm.mutable.Relation(id=number, members=members, tags=tags))


def test_a_way_that_leaves_the_box_is_read_whole(tmp_path):
    write_squares(tmp_path / "a.osm.pbf")
    found = openstreetmap.elements([tmp_path / "a.osm.pbf"] * 2, (0, 0, 1, 1))  # squares overlap, so things come twice
    assert sorted((each["type"], each["id"]) for each in found) == [
        ("node", 1),
        ("node", 2),
        ("node", 5),
        ("relation", 1),
        ("way", 1),
    ]
    assert next(each for each in found if each["type"] == "relation")["members"] == [{"type": "way", "ref": 1, "role": ""}]


def test_the_copy_of_openstreetmap_is_used_only_where_it_covers_the_place(tmp_path, monkeypatch):
    box = (-3.2, 55.02, -3.1, 55.05)
    names = [openstreetmap.name_of(openstreetmap.DEPTH, *each) for each in openstreetmap.squares(box)]
    listed = [names]
    monkeypatch.setattr(openstreetmap, "ask", lambda address, tries: json.dumps({"date": "2026-12-27", "squares": listed[0]}))
    monkeypatch.setattr(openstreetmap, "save", lambda address, path: write_squares(path))
    assert openstreetmap.read(box, tmp_path) == {"date": "2026-12-27", "elements": []}
    listed[0] = []
    assert openstreetmap.read(box, tmp_path) is None


def test_squares_meet_and_every_place_is_in_one():
    column, row = openstreetmap.squares((-3.2, 55.0, -3.2, 55.0))[0]
    west, south, east, north = openstreetmap.box_of(openstreetmap.DEPTH, column, row)
    assert west <= -3.2 < east and south <= 55.0 < north
    last = 2**openstreetmap.DEPTH
    assert all(0 <= column < last and 0 <= row < last for column, row in openstreetmap.wanted())


def test_the_sea_is_level_with_the_shore_when_the_survey_is_far_up_a_valley():
    # a survey of a strip 100 m up a hillside, a national map that falls to the shore, and nothing at sea
    national = np.repeat(np.linspace(160, -58, 300).clip(0)[None], 200, 0)
    national[:, 300 - 80 :] = np.nan
    ground = np.full(national.shape, np.nan)
    ground[90:110, 20:60] = national[90:110, 20:60]
    found = heights.patched(ground, national, 1)
    assert not np.isnan(found).any()
    assert found[:, -80:].max() < 3  # it stood as high as the survey, a wall along the coast


def test_the_sea_is_never_above_nought_where_the_map_ends_at_a_cliff():
    # the national map stops at the foot of a cliff 12 m up, and has nothing beyond it
    national = np.full((200, 300), 12.0)
    national[:, 220:] = np.nan
    ground = np.full(national.shape, np.nan)
    ground[90:110, 20:60] = 12
    found = heights.patched(ground, national, 1)
    assert found[:, 230:].max() <= 0  # it was an island 12 m high, once the sea was drawn


def test_an_empty_zip_is_not_a_whole_download(tmp_path):
    """The survey's server sometimes answers with a zip that has nothing in it."""
    for name, inside in (("empty", []), ("whole", ["a.laz"])):
        with zipfile.ZipFile(tmp_path / name, "w") as archive:
            for each in inside:
                archive.writestr(each, b"points")
    (tmp_path / "cut").write_bytes((tmp_path / "whole").read_bytes()[:40])
    assert [fetch._full(tmp_path / name) for name in ("empty", "cut", "whole")] == [False, False, True]
