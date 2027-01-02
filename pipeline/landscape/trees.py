"""Finds every tree in the laser survey, measures it and gives it a kind.

How sure we are of the kind is kept with each tree, as one of the numbers in `KNOWN` in pipeline/downloads.py.
"""

import json
import re
from collections import Counter

import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree
from shapely.geometry import LineString, Point, Polygon, shape

from ..scene import Scene
from . import gardens, ground, woods
from .grids import burn, cells
from .osm import Osm

RECORDED, WOOD, UNKNOWN, GUESSED = 0, 1, 2, 4
SHORTEST, TALLEST = 2.2, 42  # metres. Anything taller is a bird, or a pylon
PLAIN = ("broadleaf", "conifer")  # they say only whether a tree keeps its leaves
OVER = 5  # metres that a crown can hang over a road from beside it
CROWN = 6  # metres round a tree on OpenStreetMap that its crown is taken to reach at least
SHRUB = 4  # metres. Shorter than this is a shrub
CLIFF, SHEER = 4, 6  # metres. Ground that climbs more than this in 2 metres is the face of a cliff, and too steep for any tree
WIDEST = 14  # metres from its trunk to the edge of its crown. Old oaks in a park reach about this far
USUAL = 8.5  # metres that any tree may reach. Only a tree that could grow broader goes past it
BROAD = 0.6  # of its height: how far a tree that goes past it reaches at most
# These never go past it.
NARROW = ("conifer", "spruce", "douglas-fir", "larch", "scots-pine", "corsican-pine", "cypress", "irish-yew",
          "giant-redwood", "coast-redwood", "dawn-redwood", "monkey-puzzle", "lombardy-poplar")
SLIM = 0.27  # of its height: how far a birch reaches from its trunk. A birch that stands alone doesn't grow broad
# How close together trees can stand: (from this height, to this height), in metres.
BANDS = ((SHORTEST, 6), (6, 12), (12, 20), (20, 60))
# What Forestry England and OpenStreetMap call the plants in data/models/shared/plants.
STANDS = {
    "Corsican pine": "corsican-pine",
    "Scots pine": "scots-pine",
    "Birch (downy/silver)": "silver-birch",
    "Red oak": "red-oak",
    "Douglas fir": "douglas-fir",
    "Beech": "beech",
    "Norway spruce": "spruce",
    "Leyland cypress": "cypress",
    "Hybrid larch": "larch",
    "Oak (robur/petraea)": "oak",
    "Sweet chestnut": "sweet-chestnut",
    "Sycamore": "sycamore",
    "Lawsons cypress": "cypress",
    "Yew": "yew",
    "Other Cherries": "cherry",
    "Wild cherry/gean": "cherry",
    "Small-leaved lime": "common-lime",
    "Grand Fir": "douglas-fir",
    "European Ash": "ash",
    "Common alder": "alder",
    "Hornbeam": "hornbeam",
    "Horse chestnut": "horse-chestnut",
    "Holm oak": "holm-oak",
    "European Holly": "holly",
    "Wellingtonia": "giant-redwood",
    "Aspen": "poplar",
    "Black poplar": "poplar",
    "Grey poplar": "poplar",
    "Hybrid poplar": "poplar",
    "White poplar": "poplar",
    "other poplar spp": "poplar",
}
NEAR = 9  # metres from where a tree is said to be to the top of its crown
GENERA = {
    "Tilia": "common-lime",
    "Quercus": "oak",
    "Platanus": "london-plane",
    "Populus": "poplar",
    "Sequoiadendron": "giant-redwood",
    "Araucaria": "monkey-puzzle",
    "Cedrus": "cedar",
    "Rhododendron": "rhododendron",
    "Magnolia": "magnolia",
    "Sequoia": "coast-redwood",
    "Metasequoia": "dawn-redwood",
    "Taxodium": "swamp-cypress",
    "Ginkgo": "ginkgo",
    "Styphnolobium": "pagoda-tree",
}
UNLIKE = ("Magnolia grandiflora",)  # the rest of their genus looks nothing like them. This one is a tall evergreen
# Names that aren't written as they are in data/models/shared/plants, and genera with nothing after them.
ALSO = {
    "Betula pendula": "silver-birch",
    "Betula pubescens": "silver-birch",
    "Betula utilis": "himalayan-birch",
    "Betula jacquemontii": "himalayan-birch",
    "Pinus nigra": "corsican-pine",
    "Aesculus": "horse-chestnut",
    "Alnus": "alder",
    "Betula": "silver-birch",
    "Carpinus": "hornbeam",
    "Castanea": "sweet-chestnut",
    "Crataegus": "hawthorn",
    "Fagus": "beech",
    "Fraxinus": "ash",
    "Larix": "larch",
    "Picea": "spruce",
    "Rhododendron luteum": "azalea",
    "Rhododendron molle": "azalea",
    "Sophora japonica": "pagoda-tree",  # its old name
}
LISTED = 5  # metres from where trees.csv has a tree to the top of its crown
COPPER = re.compile("Fagus sylvatica.*purpurea", re.IGNORECASE)  # written many ways, such as 'Atropurpurea'
SHAPED = "pleached"  # the form of a tree that somebody trained, which a tree isn't unless a garden's file says so
WOODLAND = {"Conifer": 1, "Mixed mainly conifer": 1, "Broadleaved": 2, "Mixed mainly broadleaved": 2}
LEAN = np.array([0, 1, -1])  # towards evergreen, by the numbers in WOODLAND. 0 is outside the woods


def run(job):
    """Writes trees.npz: `x`, `y`, `height`, `spread` (from the trunk to the edge), `known` and `kind`, a number in `kinds`."""
    laser, seasons = np.load(job.work / "laser.npz"), np.load(job.downloads / "satellite.npz")
    osm, box = Osm(job.downloads / "osm.json", job.grid), job.extent
    green = {season: _greenness(seasons[season], laser["canopy"].shape) for season in ("summer", "winter")}
    survey = laser["canopy"].copy()
    mapped = _mapped(osm, box)
    closed = solid(job, osm, mapped)
    closed |= at_sea(laser["ground"], job.settings)
    survey[closed | ((green["summer"] < 0.28) & ~mapped) | of_a_cliff(survey, laser["ground"])] = 0
    survey[not_trees(survey, burn(list(osm.buildings().values()), box, 1) > 0) & ~mapped] = 0
    survey = survey.clip(0, TALLEST)
    canopy = ndimage.grey_closing(survey, size=(3, 3))  # the gaps between the twigs of bare crowns
    row, column = _tops(canopy)
    height = ndimage.maximum_filter(canopy, 3)[row, column]
    spread = _spread(canopy, row, column, height)
    real = ~slivers(laser["ground"], row, column, height, spread)
    row, column, height, spread = (each[real] for each in (row, column, height, spread))
    x, y = _trunks(row, column, _roads(job, osm, laser["brightness"]))
    x, y = box[0] + x + 0.5, box[3] - y - 0.5

    kinds = list(job.place.library.plants)
    number = {name: i for i, name in enumerate(kinds)}
    keeps_leaves = {name for name, plant in job.place.library.plants.items() if plant["colours"]["winter"]}
    winter = green["winter"][row, column]
    inventory = [
        (shape(f["geometry"]).buffer(0), WOODLAND[f["properties"]["IFT_IOA"]])
        for f in _features(job, "woods.json")
        if f["properties"]["IFT_IOA"] in WOODLAND
    ]
    wood = burn(inventory, box, 1)[row, column]
    evergreen = keeps(winter, laser["through"][row, column], wood)
    kind = np.where(evergreen, number["conifer"], number["broadleaf"])
    kind = np.where(height < SHRUB, np.where(evergreen, number["evergreen-shrub"], number["shrub"]), kind)
    known = np.full(len(x), UNKNOWN)

    def name(plant, which, how, every=False):
        """Give these trees a kind, unless they lose their leaves in winter and it doesn't, or the reverse. `every` gives it to all."""
        which = which & (every | (evergreen == (plant in keeps_leaves)))
        kind[which], known[which] = number[plant], how

    stands = [
        (shape(f["geometry"]).buffer(0), number[STANDS[f["properties"]["spis"]]] + 1)
        for f in _features(job, "stands.json")
        if f["properties"]["spis"] in STANDS
    ]
    stands.sort(key=lambda stand: -stand[0].area)  # they overlap, and the smaller one says more
    stand = burn(stands, box, 1)[row, column]
    for plant in sorted(set(STANDS.values())):
        name(plant, (stand == number[plant] + 1) & (height >= SHRUB), WOOD)
    trunks = cKDTree(np.c_[x, y])
    _single(osm, job.place.library.plants, number, trunks, kind, known)
    if job.place.trees:
        found = _listed(job.place.trees, job.place.library.plants, number, job.grid, trunks, kind, known)
        print(f"  {found:,} of the {len(job.place.trees):,} trees in trees.csv have their kind")
    for rule in job.settings.get("planting", []):
        pick(rule, job.grid, trunks, number, kind, known)
        if "at" in rule:
            continue
        if "inside" in rule:
            shapes, how = [Polygon(job.grid.to_grid(outline)).buffer(0) for outline in rule["inside"]], WOOD
        else:
            shapes = [LineString(osm.line(way)).buffer(rule["within"]) if "within" in rule else osm.area(way) for way in rule["osm"]]
            how = RECORDED
        chosen = (burn(shapes, box, 1)[row, column] > 0) & _tall(rule, height)
        if rule["plant"] in PLAIN or "inside" in rule:
            chosen &= ~_named(kind, known, number)
        name(rule["plant"], chosen, how, rule.get("every", False))
    stands_there = ~_mistaken(job.settings.get("no_tree", []), job.grid, trunks, len(x))
    x, y, height, spread, kind, known = (each[stands_there] for each in (x, y, height, spread, kind, known))
    spread = _believable(spread, height, np.isin(kind, [number[name] for name in NARROW]))
    crowns = None
    if any(wood["properties"].get("fills_gaps") for wood in job.place.woods):
        crowns = burn([Point(*at).buffer(size) for *at, size in zip(x, y, spread)], box, 1) > 0
    if added := woods.planted(job, osm, closed, canopy, crowns):
        names, *more = (np.array(column) for column in zip(*added))
        x, y, height, spread = (np.r_[one, other] for one, other in zip((x, y, height, spread), more))
        kind, known = np.r_[kind, [number[each] for each in names]], np.r_[known, np.full(len(names), GUESSED)]
        print(f"  {len(names):,} trees added to woods")
    slim = kind == number["silver-birch"]
    spread[slim] = np.minimum(spread[slim], np.maximum(height[slim] * SLIM, 0.8))
    np.savez(job.work / "trees.npz", x=x, y=y, height=height, spread=spread, kind=kind, known=known, kinds=np.array(kinds))
    print(f"  {len(x):,} trees: " + ", ".join(f"{n:,} {kinds[k]}" for k, n in Counter(kind.tolist()).most_common(8)))


def _named(kind, known, number):
    """Which trees are recorded as one kind. A line that says only that everything here is broadleaved knows less about them."""
    return (known == RECORDED) & ~np.isin(kind, [number[plant] for plant in PLAIN])


def _tall(rule, height):
    """Which trees are the height that a `planting` line asks for."""
    return (height > rule.get("taller_than", 0)) & (height < rule.get("shorter_than", np.inf))


def keeps(winter, through, wood):
    """Which trees are evergreen.

    `winter` is how green the place is from space in winter. That isn't enough, because grass and moss under a bare tree
    are green too. So a tree has to be greener, the more of a winter laser gets `through` it. What the National Forest
    Inventory says about the `wood` only tips the balance. The numbers fit the woods at Clumber Park where Forestry
    England recorded what was planted: they are right for about 19 in 20 evergreen trees and 18 in 20 bare ones.

    Without a laser survey, the shade of a hill in winter makes half of a spruce plantation look bare, so there the
    inventory nearly decides it.
    """
    unseen = np.isnan(through)
    through = np.where(unseen, 0.8, through)  # between a bare tree and a pine
    return winter > through - 0.02 - np.where(unseen, 0.5, 0.1) * LEAN[wood]


def _mapped(osm, box):
    """Under the trees that are on OpenStreetMap. Among buildings a satellite can't tell that one is green."""
    trees = [Point(osm.point(node)).buffer(CROWN) for node in osm.nodes if osm.tags[node].get("natural") == "tree"]
    return burn(trees, box, 1) > 0


def solid(job, osm, mapped=False):
    """Where nothing grows, or where a garden file says what does: buildings, our own models, water and laid-out gardens.

    A garden with keeps_trees keeps the ones that the survey found.
    """
    laid_out = [garden for garden in gardens.of(job.place) if not garden.keeps_trees]
    beside = (burn([garden.outline(osm).buffer(14) for garden in laid_out], job.extent, 1) > 0) & ~mapped
    found = [garden.outline(osm) for garden in laid_out if any("plants" in each["properties"] for each in garden.features)]
    found += [area.buffer(1.5) for area in osm.buildings().values()]
    found += [water.buffer(-1) for water in osm.drawn_water(job.settings, job.extent)]
    return (burn(found, job.extent, 1) > 0) | beside | ndimage.binary_dilation(footprints(job), iterations=1)


def at_sea(ground, settings):
    """Where the sea is, at a place that has some. Waves and boats there have heights too."""
    return ground < settings["sea"] + 0.5 if "sea" in settings else np.zeros(ground.shape, bool)


def not_trees(survey, buildings):
    """Walls, poles and birds, which are all as tall as a tree but narrower.

    The outline of a building is often mapped a few metres off, so a strip of its wall sticks out. A tree that has grown so
    tall beside a building has a wider crown. A pole or a bird is one or two points with nothing round them.
    """
    tall = survey > SHRUB
    wide = ndimage.binary_opening(np.pad(tall, 3), np.hypot(*np.mgrid[-2:3, -2:3]) < 2.5)[3:-3, 3:-3]
    wall = ~wide & (ndimage.distance_transform_edt(~buildings) < 5)
    lone = ndimage.uniform_filter((survey > SHORTEST).astype("f4"), 5) < 2.5 / 25
    return tall & (wall | lone)


def of_a_cliff(survey, ground):
    """Where the laser hit the face or the edge of a cliff, which is as high above the ground at its foot as a tree is.

    The surface has the top of the face and the ground has the bottom, within the same metre. A tree on a steep slope is
    higher than the slope climbs beside it, so it stays.
    """
    climbs = ndimage.maximum_filter(ground, 5) - ground
    return (climbs > SHEER) | (climbs > CLIFF) & (survey < climbs + 1)


def slivers(ground, row, column, height, spread):
    """What is left at the foot of a cliff: a strip of its face that would be drawn as a tree with hardly any crown."""
    climbs = ndimage.maximum_filter(ground, 9) - ground
    return (climbs[row, column] > CLIFF) & (height > SHRUB) & (height > 5 * spread)


def footprints(job):
    """The ground under every building that stands today, from the models themselves. Trees hang over paving, so not that."""
    scene = Scene(job.place)
    for osm in job.place.surveyed:
        scene.surveyed(osm)
    for building in job.place.buildings:
        if building.model and not building.former and not building.lies_on_ground:
            scene.building(building)
    points, *_ = scene.mesh.arrays()
    corners = np.asarray(points)[..., :2] + job.origin
    under = np.zeros((round(job.extent[3] - job.extent[1]), round(job.extent[2] - job.extent[0])), bool)
    # Points spread evenly over each triangle, closer together than the cells are.
    longest = np.hypot(*np.moveaxis(corners - np.roll(corners, 1, 1), -1, 0)).max(1)
    for steps in np.unique(np.ceil(longest / 0.7).astype(int)):
        steps = max(steps, 1)
        a, b = np.mgrid[0 : steps + 1, 0 : steps + 1]
        a, b = (v[a + b <= steps] / steps for v in (a, b))
        mine = corners[np.maximum(np.ceil(longest / 0.7), 1) == steps]
        weights = np.stack([a, b, 1 - a - b])
        row, column = cells(np.einsum("tck,cp->tpk", mine, weights).reshape(-1, 2), job.extent, 1)
        inside = (row >= 0) & (column >= 0) & (row < under.shape[0]) & (column < under.shape[1])
        under[row[inside], column[inside]] = True
    return under


def _roads(job, osm, brightness):
    """The cells that a road, a drive or a path covers, where the ground will be painted as one."""
    found = ground.surfaces(osm, ground.straightened(osm, brightness, job.extent))
    return burn([shape for shapes in found.values() for shape in shapes], job.extent, 1) > 0


def _trunks(row, column, roads):
    """Column and row of each trunk. The top of a crown can hang over a road, but its trunk is at the side of it.

    A tree further in than that stands in a square or a car park, and stays there.
    """
    if not roads.any() or roads.all():
        return column, row
    away, (beside_row, beside_column) = ndimage.distance_transform_edt(roads, return_indices=True)
    over = away[row, column] <= OVER
    return np.where(over, beside_column[row, column], column), np.where(over, beside_row[row, column], row)


def _features(job, name):
    path = job.downloads / name
    return json.loads(path.read_text(encoding="utf-8"))["features"] if path.exists() else []


def _greenness(bands, shape):
    """How much living leaf a satellite picture shows, from about 0 to 1, stretched to 1 m."""
    red, infrared = bands[0], bands[3]
    size = shape[0] / red.shape[0]
    return ndimage.zoom((infrared - red) / (infrared + red + 1), size, order=1)[: shape[0], : shape[1]]


def _tops(canopy):
    """Row and column of the highest point of each crown. Tall trees are looked for further apart than short ones."""
    smooth = ndimage.gaussian_filter(canopy, 1)
    found = []
    for low, high in BANDS:
        reach = round(1 + 0.105 * (low + min(high, 30)) / 2)
        around = np.hypot(*np.mgrid[-reach : reach + 1, -reach : reach + 1]) <= reach + 0.3
        found.append(
            np.argwhere((smooth == ndimage.maximum_filter(smooth, footprint=around)) & (smooth >= low) & (smooth < high))
        )
    return np.vstack(found).T


def _spread(canopy, row, column, height):
    """Each bit of canopy belongs to the nearest treetop. The radius is that of a circle with the same area."""
    leaves = np.argwhere(canopy > 1.8)
    far, nearest = cKDTree(np.c_[row, column]).query(leaves, distance_upper_bound=WIDEST + 1, workers=-1)
    leaves, nearest = leaves[np.isfinite(far)], nearest[np.isfinite(far)]
    crown = canopy[leaves[:, 0], leaves[:, 1]] > height[nearest] * 0.35  # not the bushes underneath
    return np.sqrt(np.bincount(nearest[crown], minlength=len(row)) / np.pi).clip(0.8, WIDEST)


def _believable(spread, height, narrow):
    """A survey that misses treetops in a dense wood gives those it finds the canopy of their neighbours, so a spruce can seem 28 metres across."""
    return np.minimum(spread, np.where(narrow, USUAL, np.maximum(height * BROAD, USUAL)))


def pick(rule, grid, trunks, number, kind, known):
    """Trees that a `planting` line points `at`. Somebody has looked at them, so it doesn't matter what the satellite made of them."""
    for point in rule.get("at", []):
        far, tree = trunks.query(grid.to_grid([point])[0], distance_upper_bound=NEAR)
        if np.isfinite(far):
            kind[tree], known[tree] = number[rule["plant"]], RECORDED
        else:
            print(f"  no tree at {point} to call {rule['plant']}")


def _mistaken(points, grid, trunks, count):
    """Trees that the survey seems to show, where a photograph shows none, such as a branch of a great oak that hangs over a road."""
    wrong = np.zeros(count, bool)
    for point in points:
        far, tree = trunks.query(grid.to_grid([point])[0], distance_upper_bound=NEAR / 3)
        if np.isfinite(far):
            wrong[tree] = True
        else:
            print(f"  no tree at {point} to leave out")
    return wrong


def _plant_of(species, latin, genus=None):
    """The plant that stands for a scientific name, or None if nothing in the library looks like it."""
    if COPPER.match(species):
        return "copper-beech"
    species = species.strip()
    plain = species.split(" '")[0]  # without the name of a variety
    if plain in UNLIKE:
        return None
    return latin.get(species) or latin.get(plain) or ALSO.get(plain) or GENERA.get(genus or species.split(" ")[0])


def _latin(plants):
    """The plants by their scientific names."""
    named = {name: plant for name, plant in plants.items() if plant.get("scientificName") and plant["form"] != SHAPED}
    return {plant["scientificName"]: name for name, plant in named.items()}


def _listed(listed, plants, number, grid, trunks, kind, known):
    """Trees that a council or a park's owner has listed one by one, in trees.csv. Returns how many now have their kind.

    Somebody stood beside each one, so it doesn't matter what the satellite made of it. A tree of a kind that isn't in the
    library stays as it was. Two that stand close together never share one trunk: the nearer one has it.
    """
    latin = _latin(plants)
    points = grid.to_grid([(float(row["longitude"]), float(row["latitude"])) for row in listed])
    far, tree = trunks.query(points, distance_upper_bound=LISTED)
    taken = set()
    for i in np.argsort(far):
        if not np.isfinite(far[i]):
            break
        if tree[i] in taken:
            continue
        taken.add(tree[i])
        if plant := _plant_of(listed[i]["species"], latin):
            kind[tree[i]], known[tree[i]] = number[plant], RECORDED
    return sum(1 for each in taken if known[each] == RECORDED)


def _single(osm, plants, number, trees, kind, known):
    """Trees that OpenStreetMap maps one by one, with a species or genus."""
    latin = _latin(plants)
    for node in osm.nodes:
        tags = osm.tags[node]
        if tags.get("natural") != "tree":
            continue
        species = tags.get("species") or tags.get("taxon") or ""
        plant = _plant_of(species or tags.get("genus", ""), latin, tags.get("genus"))
        far, tree = trees.query(osm.point(node), distance_upper_bound=NEAR)
        if plant and np.isfinite(far):
            kind[tree], known[tree] = number[plant], RECORDED
