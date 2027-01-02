"""Tests that streets have clear edges, with pavements and lines only where they belong."""

import json

import pytest

pytest.importorskip("scipy")
pytest.importorskip("rasterio")

from shapely.geometry import LineString, Point
from shapely.geometry import box as rectangle

from pipeline.landscape import roads, tracks
from pipeline.landscape.osm import Osm

BOX = 0, 0, 400, 400


class Flat:
    """A grid whose metres are the numbers that it is given."""

    def to_grid(self, points):
        import numpy as np

        return np.asarray(points, float)


def town(tmp_path, street, houses=True, **more):
    """One street from west to east, with a side street to the north and houses along the west half."""
    nodes = {1: (0, 200), 2: (200, 200), 3: (400, 200), 4: (200, 400)}
    ways = [([1, 2], street), ([2, 3], street), ([2, 4], {"highway": "residential", "sidewalk": "no"})]
    if houses:
        for x in range(10, 180, 20):
            first = len(nodes) + 1
            nodes |= {first + i: p for i, p in enumerate([(x, 210), (x + 8, 210), (x + 8, 220), (x, 220)])}
            ways.append(([first, first + 1, first + 2, first + 3, first], {"building": "yes"}))
    elements = [{"type": "node", "id": i, "lon": x, "lat": y} for i, (x, y) in nodes.items()]
    elements += [{"type": "way", "id": i, "nodes": n, "tags": t} for i, (n, t) in enumerate(ways, 1)]
    path = tmp_path / "osm.json"
    path.write_text(json.dumps({"elements": elements}), encoding="utf-8")
    return roads.streets(Osm(path, Flat()), {}, BOX, **more)


def test_a_street_has_a_pavement_only_beside_buildings(tmp_path):
    shapes, _ = town(tmp_path, {"highway": "tertiary", "width": "6"})
    assert shapes["asphalt"].contains(Point(100, 202.9)) and not shapes["asphalt"].contains(Point(100, 203.1))
    assert shapes["pavement"].contains(Point(100, 204)) and shapes["pavement"].contains(Point(100, 196))
    assert not shapes["pavement"].intersects(Point(350, 204))
    assert shapes["pavement"].intersection(shapes["asphalt"]).area < 0.01


def test_openstreetmap_decides_where_it_says(tmp_path):
    shapes, _ = town(tmp_path, {"highway": "tertiary", "width": "6", "sidewalk": "left"})
    assert shapes["pavement"].contains(Point(350, 204)) and not shapes["pavement"].intersects(Point(100, 196))
    shapes, lines = town(tmp_path, {"highway": "tertiary", "width": "6", "sidewalk": "no", "lane_markings": "no"})
    assert shapes["pavement"].is_empty and not lines


def test_white_lines_stop_before_a_junction(tmp_path):
    _, lines = town(tmp_path, {"highway": "tertiary", "width": "6"})
    assert [line.bounds[::2] for line in lines] == [(0, 194), (206, 400)]
    assert not town(tmp_path, {"highway": "residential"})[1]


def test_a_garden_keeps_its_own_paths(tmp_path):
    shapes, lines = town(tmp_path, {"highway": "tertiary", "width": "6"}, without=[LineString([(300, 200), (400, 200)]).buffer(20)])
    assert not shapes["asphalt"].intersects(Point(350, 200)) and max(line.bounds[2] for line in lines) <= 280.01


def test_pieces_are_packed_as_steps(tmp_path):
    shapes, _ = town(tmp_path, {"highway": "tertiary", "width": "6"})
    pieces = roads._squares(shapes["asphalt"], BOX, (100, 100))
    x = [sum(ring[0 : i + 1 : 2]) / 100 + 100 for piece in pieces for ring in piece for i in range(0, len(ring), 2)]
    assert min(x) == 0 and max(x) == 400


def test_grass_verges_beside_isolated_buildings(tmp_path):
    street = {"highway": "unclassified"}
    shapes, _ = town(tmp_path, street, infer_pavements=False)
    assert shapes["pavement"].is_empty and not shapes["asphalt"].is_empty
    shapes, _ = town(tmp_path, street | {"sidewalk": "both"}, infer_pavements=False)
    assert not shapes["pavement"].is_empty


def railway(tmp_path, *ways, survey=None):
    """Tracks from west to east at 200 metres north, and a road across them at 100 metres east."""
    nodes = {1: (0, 200), 2: (200, 200), 3: (400, 200), 4: (100, 0), 5: (100, 400)}
    nodes |= {6: (20, 201.5), 7: (80, 201.5), 8: (80, 205), 9: (20, 205)}
    elements = [{"type": "node", "id": i, "lon": x, "lat": y} for i, (x, y) in nodes.items()]
    elements += [{"type": "way", "id": i, "nodes": n, "tags": t} for i, (n, t) in enumerate(ways, 1)]
    path = tmp_path / "osm.json"
    path.write_text(json.dumps({"elements": elements}), encoding="utf-8")
    osm = Osm(path, Flat())
    found = tracks.laid(osm, survey, BOX)
    shapes, lines = roads.streets(osm, {}, BOX, railways=found)
    return roads.railways(osm, found, shapes, lines, rectangle(*BOX))


ROAD = [4, 5], {"highway": "tertiary", "width": "6"}


def test_a_road_is_laid_between_the_rails_at_a_level_crossing(tmp_path):
    shapes, _, rails, sleepers = railway(tmp_path, ([1, 2], {"railway": "rail", "gauge": "1435"}), ROAD)
    assert [(wide, line.length) for wide, line in rails] == [(1435, 200)]
    assert sum(line.length for _, line in sleepers) == pytest.approx(194)
    assert shapes["asphalt"].contains(Point(100, 200)) and not shapes["ballast"].contains(Point(100, 200))
    assert shapes["ballast"].contains(Point(50, 201.7)) and not shapes["ballast"].contains(Point(50, 201.9))


def test_a_narrow_gauge_has_its_rails_closer(tmp_path):
    _, _, rails, _ = railway(tmp_path, ([1, 2], {"railway": "narrow_gauge"}), ([2, 3], {"railway": "narrow_gauge", "gauge": "914"}))
    assert [wide for wide, _ in rails] == [762, 914]


def test_the_bank_at_the_end_of_a_bridge_has_its_track(tmp_path):
    import numpy as np

    bridge = [1, 3], {"railway": "rail", "bridge": "yes"}
    ground, canopy = np.full((400, 400), 20.0), np.full((400, 400), 0.05)
    ground[:, 250:], canopy[:, 250:] = 2, 18  # a viaduct over a valley
    canopy[:, 50:53] = 9  # a branch over the track
    shapes, _, rails, _ = railway(tmp_path, bridge, ROAD, survey={"ground": ground, "canopy": canopy})
    [(_, line)] = rails
    assert line.bounds[0] == 0 and line.bounds[2] == pytest.approx(250, abs=2)
    assert shapes["ballast"].contains(Point(100, 200)) and not shapes["asphalt"].contains(Point(100, 200))  # it goes under
    unmeasured = {"ground": np.full((400, 400), 20.0), "canopy": np.zeros((400, 400))}
    assert not railway(tmp_path, bridge, survey=unmeasured)[2]  # a river could be there


def test_a_platform_is_paved_up_to_the_ballast(tmp_path):
    track, platform = ([1, 2], {"railway": "rail"}), [6, 7, 8, 9, 6]
    shapes, *_ = railway(tmp_path, track, (platform, {"railway": "platform"}))
    assert shapes["pavement"].area == pytest.approx(210) and not shapes["ballast"].contains(Point(50, 201.6))
    assert railway(tmp_path, track, (platform, {"railway": "platform", "layer": "-1"}))[0]["pavement"].is_empty
