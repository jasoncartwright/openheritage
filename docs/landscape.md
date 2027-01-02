# The ground, trees and photographs

Buildings stand in a landscape: the shape and colour of the ground, every tree, the paths, the water and the photographs. One command makes it all from open data.

```sh
pip install -r requirements-landscape.txt
python3 -m pipeline landscape clumber-park
python3 -m pipeline map clumber-park          # to look at it
```

You don't need this to add or correct a building. It is for starting a place, or for changing a garden, a walk or the way trees are drawn.

## The steps

| Step | What it does |
| --- | --- |
| `fetch` | Downloads the laser survey, OpenStreetMap, official listings and Forestry England's woods |
| `satellite` | Downloads a satellite picture for each season |
| `country` | Makes a picture of the whole country, whose colours the ground around the place runs into. The map has [another one](publishing.md#the-site) beyond that |
| `laser` | Turns the survey into heights, and the brightness of the ground |
| `trees` | Finds each tree, measures it and gives it a kind |
| `ground` | Paints the ground from the satellite, or from the air where there is a photograph, with roads, paths and railways, light and shadow |
| `tiles` | Cuts the ground into tiles for the map, and writes the streets and railways as shapes in `roads.json`, which the map draws over it close up |
| `rocks` | Finds the height and colour of every stone, and of the cliffs, where a place has rocks |
| `features` | Writes the plants, water, paths, walks and listings, and the rivers beyond the edge |
| `photos` | Downloads the photographs and makes small copies |

Clumber Park takes about 11 minutes on a computer with four processors, and up to 7 GB of memory. About 3 of the 11 are for downloading 2.7 GB, and the finished files are 58 MB. Photographs that openheritage.uk has already come from there at once. Others take longer the first time, because Wikimedia limits how fast they can be fetched.

**Run it again after any change.** Downloads are kept, and a step is only done again if something it reads has changed: the place's files, the code or an earlier step. To do one step whatever has changed, add its name, such as `landscape clumber-park trees`.

- `build/downloads/` holds the downloads. To get a newer copy of something, such as OpenStreetMap, delete it (`osm.json`) and run the command again. Delete the whole folder when you have finished, if you need the space.
- `build/work/` holds what is made on the way, with the time and memory each step took in `steps.json`.
- `build/<place>/landscape/` and `build/<place>/photos/` are what the map reads. [Publishing](publishing.md) says how they get there.

## What a place needs

`python3 -m pipeline basic <place>` fills in most of these, and leaves alone any that are there already. They go in its `place.json`. [Clumber Park's](../data/models/places/clumber-park/place.json) is a full example, and the [schema](../schemas/place.schema.json) describes each field.

- **`extent`** is the whole area, as west, south, east and north on the place's grid, which `crs` names. **`core`** is the part drawn in most detail, around the main buildings and gardens. **`origin`** is a round number near the middle. Use whole hundreds of metres. In a place with more than 500 measured houses, or a few dozen office blocks, those outside the core are drawn plainly, with flat windows, so that phones can load them all.
- **`laser`** says which years of the Environment Agency's survey to use. To see what there is, put any year in and run `landscape <place> fetch`. If that year doesn't exist, the message lists the ones that do. On the coast of Northern Ireland it is `{"survey": 2021}`. Leave it out in Scotland, Wales and the rest of Northern Ireland, where `fetch` finds the best survey by itself. The Isles of Scilly aren't in the national programme, and have a survey of their own. `basic` finds it, and nothing else is different. **On a coast, look for a flight at low tide**: the heights of the whole country were often measured with the shore under water, which hides beaches, rocks and causeways. The Agency flies many coasts at low tide as well. Put the year of one in `low_tide`, and a `sea` that is lower than the shore you want to see. If that year has none, the message lists the ones that do. Older ones may be missing part of the place.
- **`sentinel`** names a satellite picture for each season. `basic` takes the clearest recent one. To choose for yourself, search the [Earth Search catalogue](https://earth-search.aws.element84.com/v1) in its `sentinel-2-l2a` collection for days with hardly any cloud, and use the `id`, such as `S2C_30UXE_20260624_0_L2A`. All four have to come from a square that covers the whole place. Glint, haze and waves out at sea do no harm, because the sea is painted, except where sand shows through shallow water. Clouds beside the shore do.
- **`materials`** is what most of the buildings are made of, where OpenStreetMap doesn't say. `stone` in it is what the stone looks like here, for every measured building, chimney and wall of stone. For example, `dark-stone` in a city that was darkened by smoke. `brick` does the same for brick, such as `old-brick` where it is darker and browner than new brick. `tiles` does it for roof tiles, such as `dark-clay-tile`. All three are names of materials in [openscad.md](openscad.md).
- **`sun`** is where the light comes from. It is the same for the ground and the buildings.
- **`crags`** is the kind of rock that shows on the hills, such as `schist`, for a place of rough, unfenced hillsides that no laser survey covers. From space they are one soft green, so this draws bare rock where it is steep, and rushes and heather in the grass. Where each crag is, is a guess.
- **`grass_patches`** controls the colour of the patches of rushes and heather with `crags`. Leave it at 1 for rough moorland. Where photographs show mostly green turf, use a smaller number down to 0. The crags and roughness stay the same.
- **`contours`**, when it is `true`, makes the hills that no laser survey covers from Ordnance Survey's open contours, a line for every 10 metres of height. They show the crags, gullies and summits that its heights every 50 metres round off. `start` and `basic` put it in every new place in Scotland. Leave it out of older places unless you look at everything that stands on their hills again, because the ground moves by a few metres. The heights are kept once they are made, so delete `build/downloads/<place>/laser/` after changing it.
- **`sheer_coast`** is for a coast of high cliffs that no laser survey covers, such as Fair Isle. The national map has a height only every 50 metres, so its cliffs come out as grassy slopes into the sea. This keeps the height that the land has that many metres from the coast on OpenStreetMap, such as `40`, out to the edge, and lets it fall there. Low land, beaches, slipways and piers stay as they are. It needs `sea`. It does nothing on land narrower than twice that number, so draw a small rock as a building. How high and how sheer each cliff is, is then a guess, so say so in the guide. The heights are kept once they are made, so delete `build/downloads/<place>/laser/` after changing it.
- **`bridges`** gives the height of a railway bridge that no laser survey covers, such as `[{"osm": "w23587235", "height": 43.6}]`. The ground is then banked up at both ends to meet it.
- **`levels`** gives the height of terraces that no laser survey covers, such as `[{"outline": [[-2.19245, 57.3433], [-2.1912, 57.3433], [-2.1912, 57.3421]], "height": 57.5}]`, with the longitude and latitude of each corner. The national map has only a smooth slope there. The ground inside each outline is then level, and outside it slopes back to the map's. Where two overlap, the later one counts. The ground on the map is a height every 2 metres, so draw the wall between two levels as a building that [holds the ground](#keep-the-ground-off-a-building). The heights are kept once they are made, so delete `build/downloads/<place>/laser/` after changing it.
- **`infer_pavements`** defaults to true. Set it to false where a building stands alone beside a road with grass verges. Pavements marked on OpenStreetMap are drawn either way.
- **`extend_ways`** follows the lines of roads and channels into the satellite picture for 300 metres beyond the edge. For example, `"extend_ways": ["w36939519", "w166169035"]`. Choose ways that cross the edge and continue that far on OpenStreetMap. Use roads of asphalt or setts, or rivers and streams with a width in `water`. This adds colour only. It does not extend the water surface or alter the heights. The reflections fade over the last 30 metres of a channel. For a steep stream narrower than the 2 m ground grid, put an entry like `{"stream": "w48065801", "width": 1.5}` in this list and leave it out of `water`. This paints it along the slope and under the road all the way to its mouth.
- **`water`** lists the OpenStreetMap ids of the lakes, ponds and rivers to draw. One that is mapped as an area needs only its id. One that is mapped as a line needs its width in metres too, such as `{"osm": "w97246770", "width": 12}`: measure it from the laser survey, where the channel is flat and lower than its banks. A canal on an aqueduct needs its `level`, that of the canal beside it, because the survey has the ground below the bridge. The laser survey says how high the water is, and a weir on OpenStreetMap parts what is above it from what is below. Where a river is mapped a few metres out of place, dry ground shows along one bank: `water_reach` carries the water that many metres further, under the banks, which hide it wherever they are higher. A dock, or a river that is `tidal=yes`, lies between quays: its water is flat, and deep right up to the walls. **`tide`** is how high to draw tidal water, in metres, if the survey caught it higher or lower than people usually see it. `water_colour` is for a river that photographs show as brown, not blue green.
- **`water_colour`** is the colour of that water where it doesn't reflect the sky, from photographs, such as `#6b5c48` for a muddy river. The Thames is `#46555d` at every place, so that it is the same river all the way along. The colour goes on past the edge: where any of the water reaches the edge, the map draws the rivers and lakes of the next 6 km in it too, from `rivers.json` in the downloads. It doesn't do that at a place with `sea` or `extend_ways`.
- **`sea`** is how high to draw the sea, in metres, for a place on the coast. Use the height that the survey found it at, which `fetch` says for Northern Ireland, so that the shore is where the photograph has it. That is rarely 0, because it depends on the tide. The survey of England has waves instead of a sea bed, so a bed is made up below this height, and the ground there is painted from the satellite. The same is done in Northern Ireland where no survey of the coast is used. The national map there has nothing at sea in some places and goes on as land a few metres high in others, so the satellite says where the sea is, and the ground gets a bed there. Choose satellite pictures taken at low tide, so that they show the beach, and use the height of their shore.
- **`dry`** is for land that is lower than the sea, but that a bank or a wall keeps dry, such as the way down into a road tunnel. The map draws the sea wherever the ground is lower than it, so such a place would be full of water. Give the longitude and latitude of one point in each hollow, such as `[[-3.82055, 53.28579]]`.
- **`walks`** are routes that are on OpenStreetMap, each with an id for its address. A long one, such as a national trail, is cut at the edge of the place. Where OpenStreetMap has no route, `osm` can be the paths that the walk takes instead, such as `w123;w456`.
- **`without_reeds`** lists water that has no reeds, if photographs show it, such as a moat between walls. They are otherwise drawn wherever the laser survey found something low at the water's edge.
- **`planting`** says what grows where, if you know better than the survey does. For example, that the trees along an avenue are limes. Give it OpenStreetMap ways with `osm`, or the corners of an area with `inside` where OpenStreetMap has none, such as a dell full of rhododendrons (a tree there whose own kind is recorded keeps it), or the longitude and latitude of single trees with `at`, when a photograph shows what they are. It leaves out trees that look wrong from space: a lime where the tree is green in winter. Ivy, or grass under bare trees, can cause that. If a source or photographs show that the pictures are wrong, add `"every": true`. `taller_than` and `shorter_than` pick out old trees, or young ones planted among them. A line that says only `broadleaf` or `conifer` leaves alone the trees whose kind is already recorded, in `trees.csv` or on OpenStreetMap.
- **`no_tree`** is the longitude and latitude of trees to leave out, where a photograph shows that none stands. A branch of a great oak that hangs over a road can pass for a tree of its own.
- **`felled`** is for a wood that a storm blew down, or that was felled, after the laser survey. Give the longitude and latitude of the corners of each part that has gone. No tree is drawn there, and the ground looks like open land instead of a dark woodland floor. Choose pictures from after it fell in `sentinel` too.

## Outside England

What `fetch` does in each country. [Laser surveys](laser-surveys.md) has all the open ones, with those that it doesn't read, and where there are none.

- **The coast of Northern Ireland** was surveyed from the air in 2021, with a laser and a camera, from the low tide line to about 200 metres inland. `fetch` gets both, with the national survey's heights every 10 metres for the ground behind, and the listed buildings. The shadows of cliffs and clouds are taken out of the photograph, because the map casts its own. [northern_ireland.py](../pipeline/landscape/northern_ireland.py) says how.
- **The rest of Northern Ireland** has laser surveys along its rivers, and of Belfast, the shores of Lough Neagh and 39 ancient sites, flown between 2004 and 2017. `fetch` gets those, and the national heights every 10 metres for the rest. Each has its own source in `data/sources.json`, so name the ones that it used. [rivers.py](../pipeline/landscape/rivers.py) lists them.
- **Scotland** has many surveys, and none covers it all. `fetch` takes the best that isn't empty at the place, and fills its gaps from the next. [scotland.py](../pipeline/landscape/scotland.py) lists them in order.
- **Wales** has one survey of the whole country, every metre.

`fetch` says how much of the place each survey covers and the credit its owner asks for. In `datapackage.json`, name the source and give that `credit`:

```json
{"name": "scottish-lidar", "used_for": "Shape of the ground, and heights of trees and buildings", "credit": "Crown copyright Scottish Government", "accessed": "2026-12-28"}
```

### Where there is no laser survey

`fetch` uses a map of heights instead: Ordnance Survey's every 50 metres in Great Britain, or Land & Property Services' every 10 metres in Northern Ireland. It says how much of the core has no survey. With [`contours`](#what-a-place-needs), hills in Great Britain come from Ordnance Survey's contours and are right to about a metre where they are steep. Either way the ground is smooth, so banks, ditches and terraces don't show. Railways are one exception: `fetch` cuts a level shelf for each one, and raises its platforms with the station that stands on them, from OpenStreetMap. Lakes are the other, and are levelled to their shores. No tree or building can be measured, so draw those from photographs, and mark their heights as a guess.

Trees still get a height, from an estimate. Where no survey measured the tops of things, `fetch` reads the [canopy height map](https://registry.opendata.aws/dataforgood-fb-forests/) that Meta and the World Resources Institute worked out from satellite pictures, and says what share of the place it used it for. It is right to within a few metres for a wood and can't be trusted for one tree, and it is never used where a survey measured, or over a building. Name `global-canopy-height` in `datapackage.json` when `fetch` says it was used. [canopy.py](../pipeline/landscape/canopy.py) says how.

Northern Ireland's heights are every 10 metres on paper only. On high ground they were filled in from points about 50 metres apart, which leaves flat triangles with creases between them, so `fetch` rounds them over 20 metres. A summit loses a metre or two by it.

A survey of the ground alone, or one without its points, is still worth having. Without the points there is no brightness, so the ground is painted from the satellite picture and OpenStreetMap only.

## Jumps in the ground

The heights come from surveys, coarse maps and guesses. A mistake where two of them meet can make a wall a hundred metres high, so the `tiles` step compares the finished ground with heights measured from space, and stops if it finds one of these:

- sea that stands more than 3 metres high
- ground far higher or lower than it is from space
- a wall much higher than any difference from space nearby
- a straight step 200 metres long, as at the edge of a file that doesn't match the one beside it
- a coast, but no `sea` in `place.json`. The sea would then be painted on the ground, and look like a blue carpet from close to

Real cliffs pass, because they can be seen from space too. The message says how high the jump is and where. Look there with `python3 -m pipeline around <place>`, and in `build/downloads/<place>/laser/` to see which survey the ground came from. It is nearly always a survey that stops short, is empty there or was read wrongly. Put that right, or [say so](https://github.com/OpenCommonsUK/openheritage/issues) if it is in shared code.

If the jump is really there, such as a sea stack that is too thin to see from space, or land as low as the sea, say what it is and how you know in `jumps` in `place.json`. The landscape is then made as it is. [jumps.py](../pipeline/landscape/jumps.py) has the limits.

## How ordinary buildings are measured

`basic` takes every building outline on OpenStreetMap, slides it by up to 3 metres until it sits on the building that the survey saw, splits it into rectangles, and fits a flat, gabled, hipped or lean-to roof to each. Where people have drawn the parts of a building on OpenStreetMap, such as the houses along a street, each part is measured for itself and keeps its own id, with the whole building's in `part_of`. Draw one part, and only that part gives way. Draw the whole building, and all of its parts do. So if you list a big outline, such as a row of shops, draw all of it. In Great Britain, where OpenStreetMap has nothing at all, the outline is from Ordnance Survey's OpenMap Local, and the building has an `openmap_local` id instead. A building drawn by hand only takes the place of the outlines it names, so `check` has a note for each ordinary building that still stands inside one. Walls and hedges get their height in the same way, but only from stretches that no tree or building hides. The rest are given a usual height, and say `assumed`. A wall gives way too, if a building file with a shape has its id. [measure.py](../pipeline/landscape/measure.py) says how.

- At Clumber Park, nine in ten come out within 30 cm of the heights that were measured and looked at there.
- Where the survey shows nothing, the height comes from the `height` or `building:levels` on OpenStreetMap, or is what is usual for that kind of building. Those say `"source:height": "assumed"`.
- Ruins are left out, because a roof would be wrong. So is an outline from Ordnance Survey where the laser sees nothing standing.
- The survey can't see what colour a building is, or its windows and doors. [houses.py](../pipeline/houses.py) chooses them for each from what is common in Britain, starting from the place's `materials`, so that a town isn't one house many times over. The downloads list them as guesses.
- Towers, domes and anything else with an unusual roof come out as plain blocks. Give them a file of their own.
- Run it again when OpenStreetMap or `materials` changes. It writes both files from the beginning.

## How trees get their kind

Laser finds a tree and its height, but not what it is. In order, a tree's kind comes from:

1. a `planting` line, a tree in the place's `trees.csv`, or one mapped on OpenStreetMap
2. what Forestry England says is planted there
3. whether it keeps its leaves in winter, which only says conifer or broadleaved

**`trees.csv`** is for a list of trees that somebody has made by standing beside each one, such as a council's or a park's. Look for one in any town. [Hampton Court's](../data/models/places/hampton-court-palace/trees.csv) is the example, and its `datapackage.json` describes the columns. In London, [London Public Realm Trees](https://data.london.gov.uk/dataset/london-public-realm-trees-2r45m) has over a million, with the Royal Parks'. Write the scientific name as the list has it. A tree is matched to the nearest top that the laser found within 5 metres, whatever the winter picture says, and one of a kind that isn't in the library is left as it was. Many councils' lists have no open licence, so read it first.

The map gives a tree that is only known to be broadleaved one of several looks, guessed from its height, its spread and its neighbours ([broadleaves.js](../site/public/js/broadleaves.js)). The data still says that its kind isn't recorded.

A tree is only looked for where a satellite saw something green, and not where a garden file is, because that says itself what grows there. A tree mapped on OpenStreetMap is looked for all the same, so in a town it is worth mapping the ones that matter.

To see whether a tree keeps its leaves, the pipeline looks at how green the place is in the winter satellite picture and at how much of the laser got through to the ground. The surveys are flown in winter, so nearly all of the light passes a bare tree and about half passes a pine. Green alone isn't enough, because the grass under a bare tree is green too. The first two in the list are also ignored where this says that they can't be right, such as a birch in full leaf in January.

Each tree keeps a note of which of these it was. It is `known` in the published `plants.geojson`, and the top of that file explains each answer.

## Lay out a garden

A garden that people come to see deserves better than the survey can do. Draw it in `gardens/<name>.geojson`. [The walled garden](../data/models/places/clumber-park/gardens/walled-garden.geojson) is the example, and the [schema](../schemas/garden.schema.json) lists the choices.

It is ordinary GeoJSON, so you can draw it in [geojson.io](https://geojson.io) or QGIS, with these kinds of feature:

| `kind` | What it is |
| --- | --- |
| `outline` | The edge of the garden. There has to be one |
| `lawn`, `path` | Mown grass, or a path and what it is made of |
| `bed` | Dug ground, with what grows in it |
| `meadow` | Flowers in grass or under trees, where the ground isn't dug, such as a drift of snowdrops |
| `row` | A line of plants, such as espaliers on a wall |
| `orchard` | Trees in grass. The laser survey says where each one is |
| `plants` | Single plants, each at a point |

- **A road or a yard** can be laid out like this too, for clear edges close up. Give it `keeps_trees`, so that the trees round it stay.
- **`plants`** lists what grows there. The names are the folders in [data/models/shared/plants](../data/models/shared/plants). `share` says how much of each there is.
- **`layout`** says how a bed is planted: in `rows`, or in `drifts` that run into each other. `spacing` is in metres.
- **`front`** is the side of a border that people look from. Low plants go there, and tall ones at the back.
- **`keeps_trees`**, beside `drawn_as_in`, is for a garden in a wood or among big trees. The trees that the survey found stay, and the ground keeps its own colour outside the lawns, paths and beds. Without it, everything inside the outline is mown grass, and only the plants in the file grow there and for 14 metres around. It suits a very large garden too, whose lawns, gravel walks and beds can then be drawn without planting every tree.
- **Trained fruit** faces to the left of its row as you walk along it. So with a wall on your right, it stands against the wall and faces out.
- **Pleached trees**, `pleached-lime` and `pleached-hornbeam`, are a hedge on bare stems. Give `height`, to the top, and `spread`, along the row, both measured from a photograph or the laser survey, and make `spacing` the same as `spread` so that they join up. They lose their leaves in winter, so plant them as a `row`. Clipped hedges, box edging and topiary keep theirs, and come from [the shape library](openscad.md) instead.
- **`drawn_as_in`** is the date of what you drew it from. Beds change from year to year, and nobody can work this out later.
- **Its name and OpenStreetMap ids** are in `guide.geojson`, under the same id as the garden's file.
- **Draw round a hole**, such as a pond in a lawn, with two shapes that meet. A shape can't have a hole in it.
- **Ids** decide how the plants fall, so changing one bed leaves the rest as they were.
- **`evidence`** works as it does for a building. Give it once for the whole garden, and again on a feature only where it is different. What grows in a bed is `recorded` only if a source says so. A likely choice is `typical`.
- **Trace layouts from open data only.** The brightness of the laser survey shows beds and paths well: grass is pale and gravel is a mid grey, and it is in `build/work/<place>/laser-core.npz`.

## Streets

Close up, the map draws each street of asphalt or setts with a clear edge, over the painted ground. The lines are from OpenStreetMap, moved to where the laser survey sees tarmac. OpenStreetMap seldom has more than that, so these are guesses unless it says otherwise:

- **A pavement and a kerb** run along both sides wherever there are buildings beside a street. `sidewalk` on OpenStreetMap decides it for certain.
- **A dashed white line** runs down the middle of roads from `tertiary` up that are two lanes wide. `lane_markings=no` leaves it out.
- **Railways** have ballast, sleepers and rails, from every `railway=rail`, `light_rail`, `preserved` or `narrow_gauge` that isn't in a tunnel. Draw each track on OpenStreetMap as a line of its own. `gauge` sets the rails apart. A road that crosses the track is laid between the rails, as at a level crossing. Platforms that are drawn as areas are paved.
- **On a railway bridge** the track is drawn only where the laser survey found solid ground under it, such as the banks at both ends of a viaduct. Draw the bridge itself, with its track, as a building.

Gardens in `gardens/` have paths of their own, so no streets are drawn in them. Nor are they where a photograph from the air shows the real ones, on the coast of Northern Ireland.

## Add woods that the survey misses

Where no laser survey covers a place, tree heights come from satellite pictures, and thin or young woods can be missing. If open photographs show trees where the map has none, put the edge of the wood in `woods.geojson`, with what grows there and how far apart. The [schema](../schemas/woods.schema.json) describes each field. No trees are put on buildings, water, roads or railways, or where the survey has a tree already, so the edge can be generous. The map says that where each tree stands is a guess.

Where a laser survey found a thick wood, but its trees stand too far apart on the map, draw the wood's edge in the same file with `"fills_gaps": true`. More trees are then put between them, as high as the survey measured there.

## Keep the ground off a building

The ground is a height every 2 metres, so where it is higher behind a wall than in front, it slopes through the wall and buries the doors. A ruin cut into a slope and a monument on steps have the same trouble. Put `"holds_ground": true` in the building's `model`, and the ground under it and at its edge stays below the lowest ground beside it. Then draw the walls, the steps and any floor down that far, because nothing else fills the space.

Setts, slabs and other paving that people see close up can be drawn as a thin sheet in `buildings/`, whose top is about 10 cm above the ground. Give it `"lies_on_ground": true`, and the ground stays out of it.

## Draw rocks and cliffs

The map draws the ground from a height every 2 metres, which is too coarse for a place like the Giant's Causeway. Put the edge of such a rock in `rocks.geojson`, and the map draws it more finely. The [schema](../schemas/rocks.schema.json) describes each field. There are two kinds:

| `kind` | What is drawn |
| --- | --- |
| `columns` | Every stone of a pavement or bank of columns. `width` is how far it is across one, on average, and decides how many there are |
| `cliff` | Bare rock wherever the ground inside the outline is steeper than about 50 degrees, from a height every metre. Give it a `width` only where the face is tall columns, side by side, and a `height` if they stop below broken rock |

- **Trace the edge from open data**, such as the survey's aerial photograph. The outline of a cliff can be generous, because gentle ground inside it stays as it is. Take it right to the edge of the place where the cliff goes on, and the map lets the rock run out over the next 150 metres. Columns have to be in the place's `core`.
- **`rock`** decides the colour of a cliff, because a photograph from above hardly shows one. A cliff that has weathered to another colour, such as the red mudstone of Devon, can have a `colour` taken from photographs. Limestone is drawn as mostly plain, pale rock, with clefts down it, faint beds that begin and end, and grass in patches. Sandstone, chalk and mudstone have a few faint level layers, and the others are broken rock. If the beds of limestone slope, give how steeply and which way in `dip`, from a geologist's account. Stones get how light or dark they are from the photograph. Only basalt is drawn with columns.
- **A band of another rock** in a cliff is an outline of its own, before the cliff's in the file. The red bands at the Giant's Causeway were traced between two heights in the survey.
- **The height of each stone is measured**, from the laser points on it. On the coast of Northern Ireland that is about three points for each. Elsewhere it is from the ground every half metre, which makes for smoother steps.
- **Look for pinnacles and edges that the survey has taken off.** The program that takes trees off a survey takes off thin rock too, and at Cheddar Gorge it cut up to 25 metres off the Pinnacles. Add `"cliffs": []` to `laser`, and `landscape` reads the cliffs from the laser points of `flights`. Name older flights in the list, such as `[2015]`, to use their points as well. This works in England, and wherever `flights` has points.
- **The sides of columns, the joints across them and the beds, cracks and plants on cliffs are made up.** No open survey is sharp enough to show them, so they are drawn to match photographs and what people have counted. Columns have four to eight sides, half of them six, as at the Giant's Causeway. Say so in `how`.
- **A single rock that people come to see** can have a shape of its own in `buildings/`, tagged `natural=stone`.
