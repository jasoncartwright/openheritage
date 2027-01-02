"""Paints the ground: satellite colour, made sharp with the brightness of the laser survey, with the surfaces that
OpenStreetMap knows about, lit by the sun. Two pictures are made, one of the ground under the trees and one from above.
"""

import math

import numpy as np
import rasterio
import shapely
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree
from shapely.geometry import LineString, box as rectangle

from . import cliffs, gardens, tracks
from .grids import as_bytes, burn, colour, filled, noise, sample
from .osm import Osm

WIDTHS = {
    "motorway": 11, "motorway_link": 7, "trunk": 8, "trunk_link": 6, "primary": 8, "secondary": 7, "tertiary": 6, "unclassified": 5,
    "residential": 5, "living_street": 5, "service": 3.6, "track": 2.8, "bridleway": 2.2, "cycleway": 2.4, "footway": 1.7,
    "path": 1.2, "steps": 1.8, "pedestrian": 3,
}  # fmt: skip
# Drawn in this order. Grass paths are left as the satellite shows them.
SURFACES = {
    "lawn": "#74854f", "dirt": "#94805f", "gravel": "#b3a588", "sett": "#8d8880", "ballast": "#7f7a73", "wood": "#8d7a5f",
    "asphalt": "#74736f",
}  # fmt: skip
MEANING = {
    "asphalt": ("asphalt", "paved", "chipseal", "concrete"),
    "gravel": ("compacted", "gravel", "fine_gravel", "unpaved", "pebblestone"),
    "dirt": ("dirt", "ground", "earth", "mud"),
    "sett": ("sett", "paving_stones", "cobblestone", "stone"),
    "wood": ("wood",),
    "grass": ("grass",),
}
SMALL = 15000  # square metres. A satellite mixes a lawn below this size with the streets round it, so it comes out too brown
HOW_MUCH = {"lawn": 0.8, "dirt": 0.55}  # of its colour each surface takes over the ground. Others take 0.86
USUAL = {"cycleway": "gravel", "footway": "gravel", "track": "gravel", "path": "dirt", "bridleway": "dirt", "steps": "dirt"}
WATER, UNDER_BUILDINGS, EARTH = "#26382f", "#6d655a", "#a18c69"
TOWN = 0.05, 0.1  # how much of the land is under buildings where a town begins, and how much more there is well inside it
LITTER, MOSS = "#5d5236", "#56642f"
ROADS = [road for road, width in WIDTHS.items() if width >= 5]
ASTRAY = 9  # metres that a road on OpenStreetMap can be from the real one
VIVID = 1.5  # how much stronger colours are close to the ground than in a photograph taken through a kilometre of air
FADE = 12  # metres over which a photograph runs into the painted ground
EDGE_OF_PHOTO = 3  # metres over which a picture of the ground that a place has of its own does the same
DRY = 2  # metres above the sea, and so above the waves
WET_ROCK = 0.62  # how light rock and sand that waves wash over are, next to the same when dry
CRAGGY = 20, 44  # degrees of slope at which a rough hillside begins to show rock, and at which most of it is rock
RUSHES, HEATHER = "#a39358", "#5d5638"  # the colours in the grass of a rough hillside, from summer photographs
SUNLIGHT, SKYLIGHT = (np.array(c, "f4")[:, None, None] for c in ([1.06, 1.0, 0.90], [0.52, 0.58, 0.68]))


def run(job):
    """Writes ground, above and wood pictures for the whole place and its core, and one of each garden."""
    osm, seasons, trees = (
        Osm(job.downloads / "osm.json", job.grid),
        np.load(job.downloads / "satellite.npz"),
        np.load(job.work / "trees.npz"),
    )
    satellite = seasons["spring"] * 0.5 + seasons["summer"] * 0.5
    with np.load(job.work / "laser.npz") as survey:
        railways = tracks.laid(osm, survey, job.extent)
        laid = surfaces(osm, straightened(osm, survey["brightness"], job.extent), railways)
    for name, box, size, laser in (("whole", job.extent, 1, "laser.npz"), ("core", job.core, 0.5, "laser-core.npz")):
        survey = dict(np.load(job.work / laser))
        painted, wood, water = _painted(job, osm, laid, satellite, survey, box, size)
        if (path := job.downloads / "aerial" / f"{name}.tif").exists():
            photo, shown = _photo(path, size, painted, survey["ground"])
            if "sea" in job.settings:
                photo = _without_waves(photo, survey["ground"], job.settings["sea"], size)
            shown = shown * (1 - wood)  # it shows the tops of trees, not what is under them
            painted = painted * (1 - shown) + photo * shown
        earth, bare = painted, cliffs.leafless(job.place, painted, box, size)
        if cliffs.of(job.place):
            earth = cliffs.soil(job.place, painted, box, size)
            painted = cliffs.paint(job.place, earth, survey["ground"], box, size)
        if name == "core" and job.place.rocks:
            np.save(job.work / "core-plain.npy", as_bytes(painted))  # the rocks step gives each stone its colour from this
        crowns = smooth_canopy(survey["canopy"])
        shape = survey
        if rock := job.settings.get("crags"):
            painted, lumps = rough(
                painted, survey["ground"], wood, water, rock, _roads(laid, osm, box, size), bare, size,
                grass_patches=job.settings.get("grass_patches", 1),
            )
            shape = survey | {"ground": survey["ground"] + lumps}
        lit = _lit(painted, shape, crowns, water, size, job.settings["sun"])
        np.save(job.work / f"{name}-ground.npy", as_bytes(lit))
        if name == "whole" and cliffs.of(job.place):  # the map draws a cliff as rock and earth, and mixes them itself
            light, stone = lit / np.maximum(painted, 1e-3), cliffs.stone(job.place, earth, box, size)
            np.savez(job.work / "cliffs.npz", stone=as_bytes(stone * light), earth=as_bytes(earth * light))
        np.save(job.work / f"{name}-wood.npy", as_bytes(wood))
        seen = _crowns(job, lit, survey["ground"], crowns, water, trees, box, size)
        np.save(job.work / f"{name}-above.npy", as_bytes(seen))
        if name == "core" and job.place.ground_photo:
            np.save(job.work / "ground-photo.npy", as_bytes(_ground_photo(job, lit, box, size)))
    for garden in gardens.of(job.place):
        picture, shown = garden.paint(job, lit, survey["brightness"])
        np.savez(job.work / f"garden-{garden.name}.npz", picture=as_bytes(picture), shown=as_bytes(shown))


def rough(picture, ground, wood, water, rock, kept, shore, size, *, grass_patches=1):
    """The ground of a rough hillside, and how far its lumps stand out of it in metres, for the light.

    From space, a hillside of crags, rushes and heather is one soft green. Rock is drawn where it is steep, broken up at
    random. `grass_patches` controls the colour of the rushes and heather. `shore` is how much
    of each cell is bare rock in a colour of its own, such as a shore that the tide covers. That has no grass on it, and is
    broken up all over, apart from flat sand.
    """
    shape = ground.shape
    down, right = np.gradient(ndimage.gaussian_filter(ground, 4 / size), size)
    slope = np.degrees(np.arctan(np.hypot(down, right)))
    red, green, _ = picture
    bare = ((red / np.maximum(green, 1e-3) - 0.92) / 0.14).clip(0, 1)  # what looks less green from space
    large, middling, small = (noise(shape, blur / size, seed) for blur, seed in ((14, 11), (5, 12), (1.7, 13)))
    steep = (slope - CRAGGY[0]) / (CRAGGY[1] - CRAGGY[0])
    shown = (1.6 * steep + 0.35 * bare + 0.34 * large + 0.24 * middling + 0.1 * small - 0.55) * 1.8
    open_ground = (1 - wood) * (1 - water) * (1 - kept)
    shown = np.where(steep > 0, shown, 0).clip(0, 1) * open_ground
    # A thin cloud or its shadow in one picture leaves pink and green stains, so its hues are drawn in towards the usual one.
    bright = np.maximum(picture.mean(0), 1e-3)
    hue, open_hill = picture / bright, (open_ground > 0.9) & (slope > CRAGGY[0] / 2)
    usual = np.median(hue[:, open_hill][:, ::50], 1)[:, None, None] if open_hill.any() else hue
    grassy = open_ground * (1 - shore)
    drawn_in = 0.65 * grassy * grass_patches
    picture = bright * (hue * (1 - drawn_in) + usual * drawn_in)
    patches = 0.45 * large + 0.55 * middling + 0.45 * small
    grass = picture * (1 + 0.07 * patches * grassy * grass_patches)
    for tone, much in ((RUSHES, 0.34 * (patches - 0.3).clip(0, 1)), (HEATHER, 0.42 * (-patches - 0.4).clip(0, 1))):
        much = much * grassy * grass_patches
        grass = grass * (1 - much) + colour(tone) * much
    stone = colour(cliffs.COLOURS[rock]) * (0.92 + 0.13 * small + 0.08 * middling)
    broken = shore * open_ground * ((slope - 1.5) / 4).clip(0, 1)
    grass = grass * (1 + broken * (0.16 * middling + 0.2 * small).clip(-0.6, 0.6))
    lumps = np.maximum(shown, 0.6 * broken) * (1.1 * middling + 0.45 * small) + 0.05 * small * open_ground
    return grass * (1 - 0.85 * shown) + stone * 0.85 * shown, lumps


def _roads(laid, osm, box, size):
    """How much of each cell is a road, a path, a car park or a building, which are never rough."""
    here = rectangle(*box)
    shapes = [shape for each in laid.values() for shape in each] + list(osm.buildings().values())
    return burn([shape.buffer(1.5) for shape in shapes if shape.intersects(here)], box, size).astype("f4")


def _photo(path, size, painted, ground):
    """A photograph taken from the air, and how much of each cell to take from it, up to its edges.

    Its colours are of one day, so as a whole they are matched to the painted ground, which is of a whole year.
    """
    with rasterio.open(path) as file:
        layers = file.read()
    covered = ndimage.binary_closing(np.pad(layers[3] > 0, 4), iterations=2)[4:-4, 4:-4]  # closes the seams in it
    shown = (ndimage.distance_transform_edt(covered) * size / FADE).clip(0, 1) * ndimage.grey_closing(layers[3], 5) / 255
    photo, dry = layers[:3].astype("f4") / 255, (shown == 1) & (ground > DRY)
    if dry.any():
        photo *= (np.median(painted[:, dry], 1) / np.median(photo[:, dry], 1))[:, None, None]
    photo = (photo.mean(0) + (photo - photo.mean(0)) * VIVID).clip(0.01)
    return photo, shown.astype("f4")


def _ground_photo(job, lit, box, size):
    """The place's own picture of the ground, and how much of each cell to take from it, as four layers.

    It has the sunlight and shadows of its day in it already, so it goes over the painted ground when that has been lit.
    Its colours are drawn half way to those round it, or its edge would show.
    """
    about = job.settings["ground_photo"]
    with Image.open(job.place.ground_photo) as file:
        layers = np.moveaxis(np.asarray(file.convert("RGBA")), -1, 0).astype("f4") / 255
    here = about["box"]
    rows, columns = layers.shape[1:]
    cell = (here[2] - here[0]) / columns
    shown = (ndimage.distance_transform_edt(np.pad(layers[3] > 0.5, 1))[1:-1, 1:-1] * cell / EDGE_OF_PHOTO).clip(0, 1)
    x, y = np.meshgrid(here[0] + (np.arange(0, columns, 8) + 0.5) * cell, here[3] - (np.arange(0, rows, 8) + 0.5) * cell)
    under, clear = sample(lit, box, size, x, y), shown[::8, ::8] == 1
    if clear.any():
        gain = np.median(under[:, clear], 1) / np.median(layers[:3, ::8, ::8][:, clear], 1)
        gain = np.sqrt(gain)[:, None, None]
        green = (layers[1] - layers[2]) / np.maximum(layers[:3].max(0), 1e-3)
        grassy = (green / 0.4).clip(0, 1)  # paths, stones and shadows stay grey
        layers[:3] *= gain * grassy + gain.mean() * (1 - grassy)
    layers[3] = shown
    return layers


def _without_waves(photo, ground, sea, size):
    """The photograph with wet rock where it shows water on ground that is above the sea.

    The photograph and the survey aren't of the same moment, so waves lie on the shore in it, as a dark blue rim.
    """
    low = (ground > sea - 0.5) & (ground < sea + DRY)
    waves = ndimage.binary_dilation(low & (photo[2] > photo[0]), iterations=round(1 / size))
    land = ((ground > sea) & ~waves).astype("f4")
    if not waves.any() or not land.any():
        return photo
    near = ndimage.gaussian_filter(land, 4 / size)
    rock = np.stack([ndimage.gaussian_filter(layer * land, 4 / size) for layer in photo]) / np.maximum(near, 1e-3)
    beside = ndimage.distance_transform_edt(near < 0.1, return_distances=False, return_indices=True)
    rock = rock[(slice(None), *beside)]  # far from any land, that of the nearest
    share = ndimage.gaussian_filter(waves.astype("f4"), 0.7 / size)
    return photo * (1 - share) + rock * WET_ROCK * share


def natural_colour(bands):
    """Satellite brightness as a picture from 0 to about 1, the way an eye would see it."""
    dark, bright = (np.array(v, "f4")[:, None, None] for v in ([60, 90, 70], [2050, 2010, 1800]))
    return (np.maximum(bands[:3] - dark, 0) / bright).clip(0, 1.15) ** 0.56


def town(built):
    """How much each 10 m cell is in a town, from the buildings within about 100 m of it. A satellite's picture of a street is
    mostly roofs and shadows, so it says little about the colour of the ground there."""
    share = ndimage.gaussian_filter(ndimage.uniform_filter(built.astype("f4"), 10)[5::10, 5::10], 6)
    return ((share - TOWN[0]) / TOWN[1]).clip(0, 1)


def smooth_canopy(canopy):
    return ndimage.gaussian_filter(ndimage.grey_closing(canopy.clip(0, 42), size=(3, 3)), 0.8)


def _painted(job, osm, surfaces, satellite, survey, box, size):
    """The ground without any light on it, with how wooded and how wet each cell is."""
    canopy = survey["canopy"]
    shape, extent = canopy.shape, job.extent
    top, left = round((extent[3] - box[3]) / 5), round((box[0] - extent[0]) / 5)
    part = np.s_[top : top + round(shape[0] * size / 5), left : left + round(shape[1] * size / 5)]

    def stretched(layer):
        return ndimage.zoom(layer[part], 5 / size, order=1, mode="nearest", grid_mode=True)

    picture = np.stack([ndimage.gaussian_filter(stretched(layer), 5 / size) for layer in natural_colour(satellite)])
    red, infrared = satellite[0], satellite[3]
    leaf = stretched((infrared - red) / (infrared + red + 1))
    growing = 0.35 * ((leaf - 0.25) / 0.3).clip(0, 1)
    picture = picture * (1 - growing) + picture.mean(0) * np.array([1, 1.06, 0.66], "f4")[:, None, None] * growing

    # Between the buildings of a town, whatever isn't growing is paved, and as light as the satellite saw it.
    streets = ndimage.zoom(town(burn(osm.buildings().values(), extent, 1)), 2, order=1)[part]
    streets = ndimage.zoom(streets, 5 / size, order=1, mode="nearest", grid_mode=True)
    paved = 0.85 * streets * (1 - (leaf - 0.12) / 0.2).clip(0, 1)
    light = (0.7 + 0.3 * picture.mean(0) / max(float(picture.mean()), 1e-3)).clip(0.75, 1.2)
    picture = picture * (1 - paved) + colour(SURFACES["sett"]) * light * paved
    bright = _against_surroundings(survey, size)
    picture = picture * (1 + (bright - 1) * 0.3)
    small, large = noise(shape, 1.6 / size, 2), noise(shape, 6 / size, 1)
    # Open ground that is dark to the laser is a path, soil or tarmac.
    bare = 0.62 * ((0.66 - bright) / 0.3).clip(0, 1) * (canopy < 1) * ((leaf - 0.25) / 0.45).clip(0, 1)
    picture = picture * (1 - bare) + colour(EARTH) * (0.9 + 0.072 * noise(shape, 2 / size, 3)) * bare
    wood = ndimage.gaussian_filter((canopy > 3).astype("f4"), 2.2 / size).clip(0, 1)
    moss = (0.5 + 0.28 * large).clip(0, 1)
    floor = (colour(LITTER) * (1 - moss) + colour(MOSS) * moss) * (1 + 0.1 * small)
    picture = picture * (1 - 0.86 * wood) + floor * 0.86 * wood
    picture *= 1 + 0.03 * small + 0.018 * noise(shape, 0.7 / size, 5)

    here = rectangle(*box)
    for surface, shapes in surfaces.items():
        drawn = burn([s for s in shapes if s.intersects(here)], box, size).astype("f4")
        drawn = ndimage.gaussian_filter(drawn, 0.45 / size) * HOW_MUCH.get(surface, 0.86)
        picture = picture * (1 - drawn) + colour(SURFACES[surface]) * (1 + 0.05 * small) * drawn
    wet = burn([s for s in osm.water().values() if s.intersects(here)], box, size).astype("f4")
    wet = ndimage.gaussian_filter(wet, 0.6 / size)
    picture = picture * (1 - wet) + colour(WATER) * (1 + 0.03 * large) * wet
    built = 0.7 * burn([s for s in osm.buildings().values() if s.intersects(here)], box, size).astype("f4")
    return picture * (1 - built) + colour(UNDER_BUILDINGS) * built, wood, wet


def _against_surroundings(survey, size):
    """The laser's brightness, compared with the open ground within about 14 m. Each flight is only compared with itself."""
    result = np.ones(survey["brightness"].shape, "f4")
    if np.isnan(survey["brightness"]).all():  # not every survey has it
        return result
    brightness, open_ground = filled(survey["brightness"], 1.5), survey["canopy"] < 1.2
    for number in np.unique(survey["flight"]):
        mine = survey["flight"] == number
        usable = mine & open_ground
        if not usable.any():
            continue
        weight = ndimage.gaussian_filter(usable.astype("f4"), 14 / size) + 1e-3
        around = ndimage.gaussian_filter(np.where(usable, brightness, 0), 14 / size) / weight
        usual = np.median(brightness[usable])
        result[mine] = (brightness / np.maximum(around, usual * 0.55)).clip(0, 1.6)[mine]
    return ndimage.gaussian_filter(result, 0.35 / size)


def straightened(osm, brightness, box):
    """Tarmac roads as points on the grid, by id, moved to where the laser sees them.

    People often draw a road a few metres from where it is, which puts it through the trees beside it. Tarmac is dark to
    the laser, so each piece of road is moved sideways to the darkest strip nearby, if there is a clear one.
    """
    if np.isnan(brightness).all():  # not every survey has it
        return {}
    brightness = ndimage.gaussian_filter(filled(brightness, 1.5), 1)
    aside = np.arange(-ASTRAY, ASTRAY + 0.5, 0.5)
    found = {}
    for way in osm.ways:
        tags, line = osm.tags[way], LineString(osm.line(way))
        if tags.get("highway") not in ROADS or tags.get("bridge") or line.length < 30:
            continue
        if tags.get("surface", "asphalt") not in MEANING["asphalt"]:
            continue
        along = np.linspace(0, line.length, max(2, round(line.length / 2)))
        points = np.array([line.interpolate(d).coords[0] for d in along])
        ahead = np.gradient(ndimage.gaussian_filter1d(points, 3, axis=0, mode="nearest"), axis=0)
        across = np.stack([-ahead[:, 1], ahead[:, 0]], -1) / np.hypot(*ahead.T)[:, None]
        spots = points[:, None] + across[:, None] * aside[None, :, None]
        inside = (spots > box[:2]).all((1, 2)) & (spots < box[2:]).all((1, 2))
        if inside.sum() < 15:
            continue
        seen = sample([brightness], box, 1, spots[..., 0].ravel(), spots[..., 1].ravel()).reshape(spots.shape[:2])
        seen = ndimage.gaussian_filter(seen, (10, 2.5), mode="nearest")  # about 40 m of road, and as wide as it is
        usual, darkest = np.median(seen, 1), seen.min(1)
        clear = inside & (darkest < usual * 0.85)
        if clear.mean() < 0.3:
            continue
        # The strip nearest the drawn line wins if two are as dark, and gaps are filled from either side.
        shift = aside[(seen + usual[:, None] * 0.01 * abs(aside)).argmin(1)]
        shift = np.interp(along, along[clear], ndimage.median_filter(shift, 21, mode="nearest")[clear])
        found[way] = points + across * ndimage.gaussian_filter1d(shift, 8, mode="nearest")[:, None]
    return found


def surfaces(osm, moved, railways=None):
    """Roads, paths, car parks and railways as shapes, by what they are made of.

    `moved` has better lines for some roads, and `railways` is what tracks.laid() found, if it was given the survey.
    """
    found = {surface: [] for surface in SURFACES}
    for square in (name for name, tags in osm.tags.items() if name[0] == "r" and tags.get("highway") in WIDTHS):
        found.get(_made_of(osm.tags[square], "gravel"), []).append(osm.area(square))
    for way in osm.ways:
        tags = osm.tags[way]
        road, area = tags.get("highway"), osm.closed(way) and (tags.get("area") == "yes" or "area:highway" in tags)
        if tags.get("amenity") == "parking" and osm.closed(way):
            found.get(_made_of(tags, "gravel"), []).append(osm.area(way))  # one of grass is left as it is
        elif area and (road or "area:highway" in tags):
            usual = "asphalt" if (road or tags["area:highway"]) in ROADS else "gravel"
            found.get(_made_of(tags, usual), []).append(osm.area(way))
        elif osm.closed(way) and (tags.get("landuse") == "grass" or tags.get("leisure") in ("park", "garden")):
            if osm.area(way).area < SMALL:
                found["lawn"].append(osm.area(way))
        elif road in WIDTHS and not tags.get("bridge") and tags.get("tunnel") != "yes":
            surface = _made_of(tags, USUAL.get(road, "asphalt"))
            if surface in found:
                line = moved.get(way, osm.line(way))
                # A lane that met the road where it was drawn is taken on to where it is.
                ends = [line] + [[drawn, now] for drawn, now in _joints(osm, way, moved) if way not in moved]
                found[surface] += [LineString(part).buffer(_width(tags) / 2, cap_style="round") for part in ends]
    railways = tracks.laid(osm) if railways is None else railways
    if railways:
        found["ballast"].append(tracks.bed(railways))
        # A road under a railway bridge doesn't show where the survey has the bank going on over it
        over = tracks.bed([track for track in railways if track[2]])
        if not over.is_empty:
            shapely.prepare(over)
            for surface in set(found) - {"ballast"}:
                found[surface] = [s.difference(over) if over.intersects(s) else s for s in found[surface]]
    return found


def _made_of(tags, usual):
    """The surface that OpenStreetMap gives, or the usual one if it gives none that is known."""
    return next((name for name, words in MEANING.items() if tags.get("surface") in words), usual)


def _joints(osm, way, moved):
    """Where a way joins a road that has been moved: the point on the drawn road, and the nearest on the moved one."""
    for end, point in ((osm.ways[way][0], osm.line(way)[0]), (osm.ways[way][-1], osm.line(way)[-1])):
        for road, line in moved.items():
            if end in osm.ways[road]:
                nearest = line[np.hypot(*(line - point).T).argmin()]
                if (nearest != point).any():
                    yield point, nearest


def _width(tags):
    try:
        return float(tags["width"])
    except (KeyError, ValueError):
        return WIDTHS[tags["highway"]] * (0.8 if tags.get("service") in ("parking_aisle", "driveway") else 1)


def _lit(picture, survey, crowns, water, size, sun):
    """Sunlight with shadows, and light from the sky. Under trees it is dim, but still light enough to see the floor."""
    ground, azimuth, altitude = survey["ground"], math.radians(sun["azimuth"]), math.radians(sun["altitude"])
    shadow = _shadow(ground + crowns, ground, size, azimuth, altitude)
    down, right = np.gradient(ndimage.gaussian_filter(ground, 0.6 / size), size)
    down, right = down * 1.6, right * 1.6  # slopes drawn steeper than they are, so that they show
    facing = (-right * math.sin(azimuth) + down * math.cos(azimuth)) * math.cos(altitude) + math.sin(altitude)
    facing = (facing / np.sqrt(right**2 + down**2 + 1) / math.sin(altitude)).clip(0.4, 1.5)
    tall = crowns.clip(0, 20)
    sky = 1 - 0.42 * (ndimage.gaussian_filter(tall, 3.5 / size) / 9).clip(0, 1)
    sky -= 0.22 * (ndimage.gaussian_filter(tall, 1.2 / size) / 5).clip(0, 1)
    under = ndimage.gaussian_filter((survey["canopy"] > 3).astype("f4"), 1.5 / size)
    shadow, sky = shadow * (1 - 0.42 * under), sky + (1 - sky) * 0.6 * under
    light = SUNLIGHT * facing * (1 - 0.66 * shadow) * 0.72 + SKYLIGHT * sky * 0.52
    return picture * (light * (1 - water) + 0.9 * water) * 1.02


def _shadow(surface, ground, size, azimuth, altitude):
    """How much of each cell is in shadow, found by stepping towards the sun."""
    step, rows, columns = max(size, 0.5), *ground.shape
    shadow = np.zeros(ground.shape, "f4")
    cliffs = ndimage.maximum_filter(ground[::4, ::4], round(100 / size / 4)) - ground[::4, ::4]
    tallest = max(36, float(cliffs.max()))  # no tree is taller than 36 m
    for i in range(1, int(tallest / math.tan(altitude) / step)):
        right, down = (round(v * i * step / size) for v in (math.sin(azimuth), -math.cos(azimuth)))
        here = np.s_[max(0, -down) : rows - max(0, down), max(0, -right) : columns - max(0, right)]
        there = np.s_[max(0, down) : rows - max(0, -down), max(0, right) : columns - max(0, -right)]
        above = surface[there] - i * step * math.tan(altitude) - ground[here]
        np.maximum(shadow[here], ((above - 0.25) / 1.2).clip(0, 1), out=shadow[here])
    return ndimage.gaussian_filter(shadow, 0.7 / size)


def _crowns(job, picture, ground, crowns, water, trees, box, size):
    """What a plane would see: the ground with every crown on it in the colour of its kind."""
    plants = job.place.library.plants
    near = (trees["x"] > box[0] - 10) & (trees["x"] < box[2] + 10) & (trees["y"] > box[1] - 10) & (trees["y"] < box[3] + 10)
    if not near.any():  # such as a core on an open headland
        return picture
    leaves = np.array(
        [colour(plants[kind]["colours"]["summer"] or plants[kind]["bark"]).ravel() for kind in trees["kinds"].tolist()], "f4"
    )
    tint = 1 + 0.09 * np.random.default_rng(4).normal(0, 1, (near.sum(), 1)).astype("f4")
    colours = leaves[trees["kind"][near]] * tint
    high = crowns > 1.6
    row, column = np.nonzero(high)
    middles = np.c_[box[0] + (column + 0.5) * size, box[3] - (row + 0.5) * size]
    _, nearest = cKDTree(np.c_[trees["x"][near], trees["y"][near]]).query(middles, workers=-1)
    sun = job.settings["sun"]
    azimuth, altitude = math.radians(sun["azimuth"]), math.radians(sun["altitude"])
    down, right = np.gradient(ndimage.gaussian_filter(ground + crowns, 0.5 / size), size)
    light = (-right * math.sin(azimuth) + down * math.cos(azimuth)) * math.cos(altitude) + 1.48 * math.sin(altitude)
    light = 0.55 + 0.75 * (light / np.sqrt(right**2 + down**2 + 2.2)).clip(0, 1.3)
    light *= 1 - 0.55 * (ndimage.gaussian_filter(crowns, 4 / size) - crowns).clip(0, 9) / 9
    painted = np.zeros_like(picture)
    painted[:, row, column] = colours[nearest].T
    shown = ndimage.gaussian_filter(high.astype("f4"), 0.7 / size) * (1 - water)
    return picture * (1 - shown) + painted * light * 1.05 * shown
