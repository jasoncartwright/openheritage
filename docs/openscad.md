# Shapes in OpenSCAD

This page is written by `python3 -m pipeline tidy` from [the shape library](../data/models/shared/shapes/openheritage-1.scad).

The shape of a building is an [OpenSCAD](https://openscad.org) file beside its `.geojson` file, with the same name. OpenSCAD describes solid shapes in text: you put blocks together, cut pieces out of them and repeat things with loops. Its [cheat sheet](https://openscad.org/cheatsheet/) has everything that is built in, and this page has what we add.

- **Lengths** are in metres. `x` and `y` run along the ground and `z` is height.
- **Zero** is the point in the building file's `geometry`, at the height in `ele`.
- **Turns** are in degrees, anticlockwise seen from above. `turn` in the building file turns the whole model, so that its walls line up with `x` and `y`. With 0, `x` is east and `y` is north.

A small lodge looks like this:

```openscad
use <openheritage-1.scad>

EAVES = 2.6;
FRONT = [[-4, -3], [4, -3]];  // the outside is on the right as you walk along it

part("lodge") {
  openings() {
    house([-4, -3], [4, 3], EAVES, 4.8, walls = "brick", roof = "slate");
    for (along = [1.6, 6.4]) stand(FRONT[0], FRONT[1]) translate([along, 0, 0.9])
      sash_window(1.1, 1.4, panes = [3, 2], sill = "ashlar", lintel = "ashlar");
    stand(FRONT[0], FRONT[1]) translate([4, 0, 0]) opening("flat", 1, 2.1, fill = "door", sides = "ashlar");
  }
  translate([-2.5, 0, 4]) chimney_stack([0.9, 0.7], 1.8);
}
```

Its building file says `"model": {"file": "lodge.scad", "turn": 12, "parts": [{"id": "lodge", "name": "Lodge"}]}`.

## What makes a good file

- **Put sizes at the top**, with a name for each and a comment that says where it came from. A correction is then one line.
- **Say things once.** Use loops and modules for anything repeated.
- **Make solid shapes that overlap a little.** OpenSCAD joins them and removes what is hidden inside.
- **Start walls half a metre below zero**, so that no gap shows on sloping ground.
- **Look for a shape here before you draw your own.** Windows, gables, dormers, porches, cornices, columns, railings and chimneys are all here, with settings for the usual kinds. Give them the sizes and materials that your photographs show, and write a module only for what is really unlike them.
- **Keep curves simple.** 12 to 24 sides are plenty for a column. The most is 100,000 triangles for a building, but that is for the largest and most ornate, and is no reason to be wasteful. Every triangle makes the map slower to load and to draw, so use them where people will see the difference. Most buildings need far fewer.
- Text, `import()` and `surface()` don't work, because files can't read anything but this library.

## Parts

Use `part()` when there is something to say about one piece of a building that isn't true of the rest: another date, a different source, or that it is inside, underground or gone. List each one in the building file's `model`, where it can have a `start_date`, an `end_date` and its own `evidence`. Give any piece a part if you like. If the building file lists parts, everything has to be in one, and if it doesn't, don't use `part()`.

A part that has gone from a standing building stays in that building's file, with an `end_date`. A whole building that has gone goes in `former/`.

## Rooms, caves and passages

A part whose `where` is `inside` or `underground` is a room, and the map shows it when a visitor presses "See inside". **Draw the space in it, not its walls.** The map turns that shape inside out, so that its sides become the walls, floor and ceiling, and leaves out whichever wall is in the way. Pillars, benches and altars are cut out of the space with `difference()`, and so stand in the room. Rooms that open into each other are one shape, and a doorway is a space too.

```openscad
part("cellar") difference() {
  material("cut-rock") box([1, 1, -4], [7, 4, -1]);
  material("ashlar") translate([4, 2.5, -4.1]) cylinder(r = 0.3, h = 3.2, $fn = 12);  // a pillar
}
```

## Using the OpenSCAD app

You don't need it, because `preview` draws the file. If you like to see changes as you type, tell the app where the library is by setting `OPENSCADPATH` to `data/models/shared/shapes`, and use a [recent snapshot](https://openscad.org/downloads.html#snapshots), because the last stable release is from 2021 and very slow.

## Saying what things are

### part

`part(id)`

One named part of the building, such as "nave". Its name is an `id` in the building file's `parts`, which says when it was built, whether it is still there, and what about it is a guess. A part can be made in several goes.

### material

`material(name)`

What something is made of: the name of a folder in data/models/shared/materials. Everything needs one, and so does anything taken away with `difference()`, because the sides of the hole are made of it. If it is all one material, put `material()` around the `difference()` instead.

## Blocks

### box

`box(from, to)`

A block from one corner to the opposite one, each [x, y, z].

### house

`house(from, to, eaves, ridge, walls, roof, along = "x", hip = 0, overhang = 0.25, base = -0.5)`

A block with a pitched roof. `from` and `to` are the corners of its ground plan, [x, y]. The ridge runs along "x" or "y". `hip` is how far each end of the ridge is from the end wall, and 0 gives gables.

### lean_to

`lean_to(from, to, low, high, walls, roof, up = "y", base = -0.5)`

A block whose roof is one slope, such as a lean-to. `low` and `high` are the heights of its two edges, and it climbs towards `up`, which is "x", "-x", "y" or "-y".

### chimney

`chimney(size, height, stone = "brick", pots = 2)`

A brick or stone chimney with its pots, standing on [0, 0, 0]. `size` is [x, y] and `height` is without the pots.

## Things on walls

### stand

`stand(from, to)`

Stands what follows against a wall that runs between two points on the ground, [x, y]. There, x is the distance along the wall, z is still height, and minus y points out of it. The outside is on the right as you walk from `from` to `to`.

### slab

`slab(depth, proud = 0)`

Gives a flat drawing some thickness and stands it upright. Draw it as [distance along, height]. It reaches `depth` into the wall and stands `proud` of it.

### arch

`arch(kind, width, height, rise)`

The outline of a window, door or arch, to use with `slab()`. It is centred on 0 and stands on 0, and `height` is to its very top. `kind` is "flat", "round", "pointed", "segmental", "four-centred" (the low, wide arch of Tudor buildings) or "circle". `rise` is the height of the curved piece.

### openings

`openings()`

Cuts openings through whatever comes first. Everything after that should be an `opening()`, moved to where it goes.

### opening

`opening(kind, width, height, depth = 0.15, fill, sides, ring, ring_width = 0.2, proud = 0.05, sill, rise)`

A window, door or archway for `openings()`, standing on 0 and facing minus y. `depth` is how far back the glass or door sits, and `fill` is its material. Leave `fill` out to see through, and make `depth` more than the wall's thickness. `sides` is what the sides of the hole are made of. `ring` is the material of a raised surround, and `sill` of a sill.

### buttress

`buttress(width, stages, slope = 1.4, base = -0.5)`

A buttress in the middle of its place on the wall. `stages` go up from the ground, each [how far it stands out, the height it ends], and each one slopes back to the next.

### ruined_wall

`ruined_wall(from, to, thick, tops, base = -0.5)`

A ruined wall between two points on the ground, [x, y], with its thickness to the left of the way from `from` to `to`. `tops` follows its broken top, each [distance along, height], from 0 to the far end. What follows is cut out of it, drawn flat as [distance along, height], such as an `arch()` that has been moved to its place.

### battlements

`battlements(path, thick, from, sill, top, merlon = 1.5, gap = 0.75, closed = false, cap = 0.12)`

A parapet with battlements along a path of points on the ground, [x, y], with its thickness to the left of the way along it. It is solid from `from` up to `sill`, and the merlons stand up from there to `top`, each about `merlon` wide with about `gap` between them. A path with many short pieces makes the parapet of a round tower, and `closed` joins its end to its beginning. `cap` is the height of a coping that stands out a little round the top, and 0 leaves it out.

### tower

`tower(path, from, roof, sill, top, walls, floor = "lead", thick = 0.6, merlon = 1.5, gap = 0.75, batter = [0, 0], string)`

A solid castle tower on an outline of points on the ground, [x, y], anticlockwise, with a flat roof behind battlements. `from` is the foot of its walls, `roof` the height of its roof, and `sill` and `top` the two heights of the battlements, which are `thick`. `batter` is how far the foot of the walls slopes out and how high the slope goes, and works only for an outline without hollows. `string` is the height of a thin band round it.

## Windows

These are drawn piece by piece, so that the frame, the bars and the glass each catch the light. They stand on 0, centred, and face minus y, as an `opening()` does. Inside `openings()` they are set back in a real hole, `depth` deep. Anywhere else, moved to where they go with `stand()`, they sit on the face of the wall, and need no hole.

They share these settings. `kind` and `rise` are the shape of the head, as for `arch()`. `glass` is what is in it. `sides` is what the sides of the hole are made of. `ring` is the material of a raised surround, `ring_width` wide and standing `proud` of the wall. `sill` is the material of a sill, `lintel` of a row of bricks or stones over the head, and `keystone` of a block in the middle of that. Leave out whatever the photograph doesn't show.

A sash of "six over six" takes about 250 triangles, one with no bars 100, a mullioned window 100 to 750 and a traceried one 400 to 600. For more than about a hundred windows, or for those that nobody comes close to, use `opening()` with a picture of one, such as `fill = "sash-window"`, which takes about 40.

### sash_window

`sash_window(width, height, panes = [3, 2], below, fan = 0, kind = "flat", rise, depth = 0.12, frame = "white-paint", glass = "window-glass", sides, ring, ring_width = 0.15, proud = 0.04, sill, lintel, keystone)`

A window whose two halves slide up and down, as in most houses from about 1700 to 1914. The upper half stands a little in front of the lower. `panes` is how many panes of glass each half has, [across, up], so [3, 2] is the Georgian "six over six" and [1, 1] is late Victorian. `below` is for a lower half that is different. `fan` puts that many panes like the slices of a cake in a round head.

### casement_window

`casement_window(width, height, lights = 2, panes = [1, 3], transom, top = [1, 1], kind = "flat", rise, depth = 0.1, frame = "white-paint", glass = "window-glass", sides, ring, ring_width = 0.15, proud = 0.04, sill, lintel, keystone)`

A window with lights side by side that open like doors, as in cottages. `lights` is how many, and `panes` how many panes of glass each has, [across, up]. `transom` is the height of a thicker bar across it, with smaller lights above, whose panes are `top`. For leaded lights, use a `glass` such as "leaded-panes" or "diamond-leads", and `panes = [1, 1]`.

### mullioned_window

`mullioned_window(width, height, lights = 2, transoms = [], head = "flat", kind = "flat", rise, depth = 0.22, stone = "stone", glass = "leaded-panes", bar = 0.12, hood = false, sides, ring, ring_width = 0.15, proud = 0.04, sill, lintel, keystone)`

A stone window of several lights, as in Tudor and Jacobean houses. `lights` is how many side by side, with a mullion, `bar` wide, between them. `transoms` are the heights of the stone bars across it. `head` is the shape at the top of each light: "flat", or any other `kind` of arch. `hood` puts a stone moulding over the window that turns down at its ends.

### tracery_window

`tracery_window(width, height, lights = 3, style = "geometric", kind = "pointed", rise, depth = 0.35, stone = "stone", glass = "leaded-panes", bar = 0.12, hood = false, sides, ring, ring_width = 0.18, proud = 0.05, sill, lintel, keystone)`

A church window with real stone tracery. `lights` is how many tall openings it has, and `style` what fills its head: "Y" or "intersecting" (bars that curve on and cross, about 1300), "geometric" (circles, from about 1250), "reticulated" (a net of ovals, about 1320 to 1350), "perpendicular" (upright panels, about 1350 to 1540) or "plain" (the lights only). It is "pointed" unless `kind` says otherwise, and `rise` is how high its curved head is.

### round_window

`round_window(width, height, bars = "cross", count = 8, depth = 0.15, frame = "white-paint", glass = "window-glass", sides, ring, ring_width = 0.15, proud = 0.04, keystone)`

A round or oval window. `bars` is "cross", "spokes" (as many as `count`), "petals" (a rose window with `count` of them) or "none". Give a `height` for an oval. Its lowest point is at 0.

## Trim

### gable

`gable(width, eaves, ridge, walls, coping = "ashlar", kind = "straight", up = 0.3, thick = 0.4, foot, finial = false)`

The end wall of a pitched roof, where it stands up above the slates. It is centred on 0 in `stand()`, `thick` into the building. `eaves` and `ridge` are the heights of the roof, and the wall stands `up` above them. `kind` is "straight", "stepped" (the crow steps of Scotland) or "shaped" (the curves of a Dutch gable). `coping` is the material along its top. `finial` puts a ball on the point. `foot` is where the wall begins, or the eaves if it is left out.

### bargeboards

`bargeboards(width, eaves, ridge, out = 0.3, boards = "white-paint", kind = "plain", deep = 0.25, post = false)`

The boards along the edges of a roof that hangs over its end wall, as on Victorian lodges. It is centred on 0 in `stand()`. `out` is how far they stand from the wall. `kind` is "plain" or "scalloped", and `post` adds a post at the point that hangs down and stands up.

### dormer

`dormer(width, height, slope, walls = "render", roof = "slate", kind = "gabled", rise, overhang = 0.12)`

A window in a roof. Zero is the middle of the foot of its front, on the slates, and it faces minus y. `height` is to its eaves. `slope` is how steep the main roof is: metres up for each metre back. It goes back until it meets that roof. `kind` is "gabled", "hipped", "flat" or "sloping" (one slope that is less steep than the roof), and `rise` is the height of its own roof. What follows is its window, on 0 in the middle of the front, moved to its sill, and set in a real hole.

### bay

`bay(width, out, height, walls, roof = "lead", kind = "canted", rise = 0.3, foot = -0.5)`

A bay that stands out from a wall, for a window on each of its sides. Zero is the middle of its place on the wall, and `out` how far it comes. `kind` is "canted" (sloping sides), "square" or "bow" (curved). It is solid from `foot` to `height`, with a roof that rises by `rise`. What follows is drawn on every side, in the middle, and in a real hole. There, `$wide` is the width of that side, so `translate([0, 0, 0.8]) sash_window($wide - 0.3, 1.7)` fits them all.

### porch

`porch(width, out, eaves, ridge, walls = "stone", roof = "slate", kind = "walls", door = ["pointed", 1.3, 2.3], trim, coping, base = -0.5)`

A small covered entrance. Zero is the middle of its place on the wall, and it comes `out` towards minus y. `kind` is "walls", with an arch in the front, or "posts", open and made of timber. `eaves` and `ridge` are the heights of its roof. `door` is the arch of the "walls" kind, [kind, width, height]. `coping` gives its gable a stone edge. Draw the door inside by itself.

### portico

`portico(width, out, height, columns = 2, radius = 0.2, order = "doric", stone = "ashlar", rise = 0.7, flutes = false)`

A porch of columns in front of a grand door. Zero is the middle of its place on the wall, at the foot of the columns, and it comes `out` towards minus y. `height` is to the top of the columns. `columns` is how many stand in front, and `order` is as for `column()`. Above them is a beam, then a triangular pediment `rise` high, or a flat top if `rise` is 0.

### pediment

`pediment(width, height, kind = "triangular", stone = "ashlar", field, out = 0.2, deep = 0.05)`

A triangular or curved top for a door, a window or a whole front. It stands on 0 in `stand()`, `width` wide and `height` high at the middle. `kind` is "triangular" or "curved". The middle is `field`, and `out` is how far its edges stand in front of the wall. `deep` is how far it goes back.

### cornice

`cornice(path, top, out = 0.35, high = 0.4, stone = "ashlar", kind = "moulded", closed = false)`

A moulding along the top of a wall. `path` is points on the ground, [x, y], with the outside on the right as you walk along it, and `closed` joins its end to its beginning. `top` is the height of its top, `out` how far it comes and `high` how deep it is. `kind` is "moulded" (three steps), "dentils" (with a row of small blocks), "brackets" (with larger ones, further apart) or "plain" (one square band, for a string course or a plinth).

### corner_stones

`corner_stones(height, stone = "ashlar", long = 0.6, short = 0.32, course = 0.32, proud = 0.03, base = 0)`

Larger stones up the corner of a building, long and short by turns. Zero is the foot of the corner, and the two walls run from it along x and y, so turn it for the other corners. `long` and `short` are how far the stones reach along a wall, and `course` is how high each is.

### column

`column(height, radius, order = "doric", stone = "ashlar", flutes = false, sides = 16)`

A column with its base and its head, standing on 0. `radius` is at the foot, and it narrows towards the top. `order` is "doric" (plain rings), "ionic" (scrolls), "corinthian" (leaves) or "plain" (a shaft with a square block at each end).

### pilaster

`pilaster(width, height, order = "doric", stone = "ashlar", out = 0.1)`

The same as a column, but flat against a wall: centred on 0 in `stand()`, standing on 0, `width` wide and `out` from the wall.

### railings

`railings(path, height = 1.1, iron = "black-iron", gap = 0.13, post = 2.4, heads = "spikes")`

Iron railings along a path of points, [x, y], or [x, y, z] where the ground or the steps rise. `gap` is between the middles of the uprights, and `post` between the thicker posts. `heads` is "spikes", "balls" or "none". Each metre takes about 350 triangles, or 150 with no heads, so make the `gap` larger for a long line that nobody comes close to.

### balustrade

`balustrade(path, height = 0.95, stone = "ashlar", gap = 0.27, pier = 2.8, kind = "turned")`

A stone balustrade along a path of points on the ground, [x, y], or [x, y, z] at the foot of the balusters. `gap` is between the middles of the balusters, and `pier` between the square piers, which also stand at each corner. `kind` is "turned" or "square". Each metre takes about 300 triangles. For one seen from far off, put the `balustrade` material on a thin box.

## Chimneys

### chimney_stack

`chimney_stack(size, height, stone = "brick", cap = "stepped", trim, bands = [], foot = 0, pots = 2, pot = "round", pot_height = 0.5, clay = "clay-pot")`

A chimney with more to it than `chimney()`, standing on 0. `size` is [x, y] and `height` is without the pots. `cap` is its top: "stepped" (courses of brick that come out one by one), "moulded" (a stone cornice) or "slab" (one flat stone). `trim` is what the cap is made of. `bands` are the heights of thin bands round it. `foot` is the height of a thicker foot. `pots` is how many stand in a row along the longer side, or [across, deep], and `pot` is their kind, as for `chimney_pot()`.

### chimney_pot

`chimney_pot(kind = "round", height = 0.5, clay = "clay-pot")`

One chimney pot, standing on 0. `kind` is "round", "square", "crown" (with points round its top), "octagonal" (with a wide foot) or "cowl" (a cap on legs that keeps out the rain).

### tudor_chimney

`tudor_chimney(shafts, height, foot = 1, radius = 0.3, patterns = ["twisted", "octagonal"], stone = "brick", trim)`

The tall brick chimneys of a Tudor house, on 0: a row of `shafts` on one foot. `foot` is the height where they begin and `height` that of their tops. `patterns` are taken in turn: "twisted", "octagonal", "ribbed", "round" or "diamond" (a square set cornerwise). `radius` is of one shaft. The row runs along x.

### chimney_breast

`chimney_breast(width, out, shoulders, stack, stone = "brick", base = -0.5)`

A chimney that climbs the outside of a wall, centred on 0 in `stand()`. `width` and `out` are its size at the ground, and `stack` its size above, [along the wall, out]. It narrows between the two heights of `shoulders`. Put a `chimney_stack()`, moved to the second of them, on top.

## Stones

### rough_stone

`rough_stone(size, seed, taper = 0.3, slope = 0, sunk = 0.4)`

An uneven stone that stands on 0, for a stone circle, a boulder or a rough marker. `size` is [how wide, how thick, how high]. `taper` is how much narrower it is at the top, from 0 to 1, and `slope` how much lower its top is at one side, in metres. `sunk` is how far it goes on below the ground. Each `seed` makes another shape, which is always the same.

## Hedges and topiary

### hedge

`hedge(path, width, height, closed = false, narrow = 0.1, round = 0.08, plant = "hedge", base = -0.3)`

A clipped hedge along a path of points, each [x, y], or [x, y, height of the ground] where the ground slopes. The path runs down the middle of the hedge, whose top follows the ground. `closed` joins its end to its beginning. `narrow` is how much of its width it loses towards the top, and `round` how far its shoulders are cut off. `plant` is a material: "box-hedge", "yew-hedge", or "hedge" for anything else.

### edging

`edging(outline, width = 0.3, height = 0.35, plant = "box-hedge", base = -0.2)`

A low clipped edging round the inside of a bed or a panel of a parterre, whose `outline` is points on the ground, [x, y]. Put several outlines in a loop for a pattern. What is drawn inside it, such as gravel or flowers, is up to you.

### hedge_arch

`hedge_arch(width, thick, height, opening = [1.3, 2.2], over = 0.5, plant = "hedge", base = -0.3)`

An archway cut through a hedge, in the middle of its place along x. `opening` is [how wide, how high] the way through is, and `over` is how far the leaves rise above the rest of the hedge there, in a curve.

### clipped_cone

`clipped_cone(height, radius, blunt = 0.12, plant = "yew-hedge", sides = 20)`

A clipped cone standing on 0. `blunt` is how wide its tip is beside its foot, from 0 to 1.

### clipped_pyramid

`clipped_pyramid(height, width, blunt = 0.1, plant = "yew-hedge")`

A clipped pyramid or obelisk with four sides, standing on 0. `width` is along one side of its foot.

### clipped_ball

`clipped_ball(radius, stem = 0, plant = "box-hedge", sides = 20)`

A clipped ball. With a `stem` it stands on a bare trunk that high, as a bay or a holly in a tub does.

### clipped_dome

`clipped_dome(radius, height, plant = "yew-hedge", sides = 20)`

A clipped dome or bun standing on 0, whose sides go straight up before they curve over.

### clipped_tiers

`clipped_tiers(height, radius, count = 4, plant = "yew-hedge", sides = 20)`

A tree clipped into a stack of `count` round tiers, each smaller than the one below, on a stem that shows between them.

### clipped_spiral

`clipped_spiral(height, radius, turns = 4, deep = 0.45, plant = "yew-hedge", sides = 20)`

A cone clipped into a spiral that winds up it `turns` times.

## Round and pointed things

### turned

`turned(profile, sides = 24)`

Something turned on a lathe, such as an urn, a column or a finial. `profile` goes from the bottom to the top, each [radius, height].

### dome

`dome(radius, height, sides = 24, rings = 6)`

A dome standing on 0. A `height` equal to the radius makes half a ball.

### pinnacle

`pinnacle(width, height)`

A square pinnacle standing on 0: a shaft, a little cap and a spirelet.

### bar

`bar(from, to, width)`

A square bar between two points in the air, each [x, y, z].

## Clocks

### clock_hands

`clock_hands(time = [10, 10])`

The hands of a clock, which the map turns to the time in the United Kingdom. Move it to the middle of the dial. Draw the hour hand first and then the minute hand, both as they are at twelve, with `clock_hand()` or any other shapes: z is up, x is towards three o'clock and minus y comes out of the dial. Give each its own `material()`, and keep both clear of the dial, so that they can turn. `time` is what they show in pictures and downloads, as [hour, minute], and has to be the same for every clock of a building. For a clock that has stopped in life, draw the hands without this.

### clock_hand

`clock_hand(length, width = 0.06, tail = 0.1, tip, out = 0.02, thick = 0.02)`

One plain hand for `clock_hands()`, pointing at twelve. `length` is from the middle to its tip, `tail` is how far it goes past the middle, and `tip` is how wide it is at the end. Its back is `out` in front of zero, and it is `thick`.

## Materials

| Name | What it is |
| --- | --- |
| `aluminium` | Bare aluminium |
| `aluminium-lattice` | Sheet painted with a lattice of thin aluminium rods, and clear between them |
| `army-green-paint` | The dark brownish green paint of army guns and vehicles |
| `ashlar` | Smooth, finely jointed stone, for sills, cornices and copings |
| `ballast` | Broken stone under a railway, reddish grey |
| `balustrade` | Stone balusters with gaps between, for long balustrades seen from far off. Stretched once over its height |
| `bare-earth` | Trodden earth with dead leaves on it |
| `bare-rock` | Grey rock that nobody has cut, with lichen, such as a standing stone |
| `bare-sarsen` | Pale grey sandstone or granite in one piece, rough but without lichen |
| `bark` | Grey-brown bark, on the trunks and branches of a rustic shelter |
| `basalt` | Sawn basalt, dark grey |
| `basalt-blocks` | Dark grey basalt in squared blocks with pale joints, as in St Edward's Church on Sanday |
| `basalt-rubble` | Rough basalt of all sizes, dark grey and pinkish brown, in wide joints of pale lime mortar |
| `black-boards` | Upright boards stained black, for walls |
| `black-clock-dial` | Black clock dial with a white ring for the hours, for hands that turn |
| `black-clock-face` | Black clock dial with a white ring for the hours and gilt hands |
| `black-iron` | Black painted iron, for railings |
| `blackened-stone` | Sandstone blocks that soot and weather have turned nearly black |
| `bleached-oak` | Oak bleached pale grey by the sun, for fences of split pales, field gates and posts |
| `blue-glass` | Blue tinted glass that nobody can see into |
| `blue-green-paint` | Pale blue-green painted boards |
| `blue-grey-paint` | Blue-grey painted iron |
| `blue-paint` | Light blue painted iron |
| `box-hedge` | Clipped box: small bright leaves |
| `brick` | Red brick with pale mortar |
| `brick-lintel` | Flat arch of rubbed brick over a window |
| `bright-gold-paint` | Bright gold letters, as on the front of an inn |
| `bright-orange-brick` | Bright orange brick in thin courses with pale mortar |
| `bronze` | Bronze that has weathered to a dark greenish brown, for statues |
| `brown-brick` | Old brown stock brick with pale mortar |
| `brown-bronze` | Bronze worn to a light greenish brown, for statues |
| `brown-clay-tile` | Clay roof tiles that are brown, or have weathered to it |
| `brown-concrete` | Brown-grey concrete, stained by the weather |
| `brown-granite` | Pinkish brown granite, dressed smooth, for monuments |
| `brown-render` | Cement render in an even pinkish brown with fine dark specks, such as on Bembridge Windmill |
| `brown-rubble` | Rough reddish brown stones in thin courses with pale joints, as in the old jail at Stirling |
| `brown-sandstone` | Warm brown sandstone in narrow, even courses |
| `brown-setts` | Small square setts of brown and grey stone |
| `buff-gravel` | Fine buff gravel, for paths and forecourts |
| `buff-ragstone` | Rough buff and grey stones in uneven courses, as in the walls of the Tower of London |
| `buff-sandstone` | Buff brown sandstone in narrow, even courses, darkened by the weather |
| `caen-stone` | Pale, smooth limestone in large blocks, as at the corners of the White Tower |
| `carriage-maroon` | Dark red paint, as on railway carriages |
| `carriage-red` | Dark red paint, as on railway carriages |
| `carved-dark-stone` | Grey-brown sandstone carved in one piece, darkened by smoke, such as a statue |
| `carved-grey-stone` | Grey stone, worn and without joints, for something carved from one block |
| `carved-red-sandstone` | Red sandstone, worn and without joints, for something carved from one block |
| `carved-stone` | Pale stone, worn and without joints, for something carved from one block |
| `casement-window` | White casement window with two lights side by side. Stretched once over the opening |
| `chalk-and-flint` | Old church walls of rough chalk blocks with dark flints among them |
| `cladding` | Grey metal cladding |
| `clay-pot` | Clay chimney pot |
| `clay-tile` | Red clay roof tiles |
| `climbing-leaves` | Small fresh green leaves, one over the other, as of ivy or a climbing rose on a wall |
| `clipped-top` | The sunny top of a broad clipped hedge, with brown patches where it was cut hard |
| `clock-dial` | Blue clock dial with gilt numerals on a stone ground, for hands that turn |
| `clock-face` | Blue clock dial with gilt numerals on a stone ground |
| `cobbles` | Small rounded cobbles, grey and brown, as in a stable yard |
| `concrete` | Plain concrete |
| `coursed-golden-rubble` | Rough golden brown stones in wandering courses, as in the gatehouse of Edinburgh Castle |
| `crag` | Dark volcanic rock, broken into slanting shards, with weeds in the cracks, as at Edinburgh Castle |
| `cream-paint` | Cream painted wood or plaster |
| `cream-render` | Render painted a warm cream, or lime render of that colour |
| `cut-rock` | Pale sandstone cut away with picks, such as the walls of a room in a cliff |
| `damp-ragstone` | Ragstone that is dark with damp, as at the foot of a wall |
| `dark-blue-paint` | Dark blue painted wood, as on a shopfront |
| `dark-brick` | Old brick darkened to a dull brown |
| `dark-bronze` | Bronze that is nearly black, for statues that are waxed |
| `dark-brown-brick` | Brown brick that soot has darkened |
| `dark-clay-tile` | Old clay roof tiles that have gone dark brown and grey |
| `dark-green-paint` | Dark green painted iron |
| `dark-olive-paint` | Dark olive green painted sheets, as on a shed by a harbour |
| `dark-red-brick` | Dark red-brown brick |
| `dark-red-clay-tile` | Clay roof tiles of a dark purplish brown |
| `dark-red-paint` | Dark red paint, as on doors |
| `dark-red-sandstone` | Darker, weathered red sandstone |
| `dark-rock` | Dark purple-brown rock that nobody has cut |
| `dark-rubble` | Rough grey and brown stones of all sizes darkened by smoke, as in an old Edinburgh wall |
| `dark-sandstone` | Sandstone darkened by the weather, without joints |
| `dark-slate` | Dark grey roof slates, small and close in colour |
| `dark-stone` | Sandstone blocks darkened by smoke, as in Edinburgh |
| `dark-thatch` | Straw thatch that has weathered to dark brown |
| `dark-timber` | Dark stained timber |
| `dark-verdigris` | Bronze that has gone dark green in the weather, for statues |
| `darkened-stone` | Sandstone blocks, darkened by soot and weather |
| `deep-blue-paint` | Deep blue painted wood or iron |
| `diamond-leads` | Small diamond panes of dark glass set in lead, as in old church windows |
| `door` | Dark green panelled door. Stretched once over the opening |
| `dry-grass` | A tuft of last year's grass, dry and bent over. Stretched once over the shape |
| `dull-clay-tile` | Clay tiles that have weathered to a dull brown-red |
| `faded-brick` | Old brick that has faded to a pinkish grey, with pale mortar |
| `fine-ashlar` | Smooth, pinkish grey sandstone with very fine joints |
| `flint` | Flint cobbles laid in rows in brown mortar |
| `fresh-white-paint` | Wood freshly painted a clean white |
| `garden-brick` | Old brick, faded and stained, as in a garden wall |
| `gilding` | Gold leaf, for finials, crowns and weathervanes |
| `glass` | Greenhouse glass with white bars. The picture is stretched once over each opening |
| `glass-wall` | The glass front of an office block, with a pale band at each floor |
| `gold-leaf` | Gilded metal or carving |
| `gold-paint` | Gold leaf or gold paint, for details |
| `golden-limewash` | Limewash in the golden yellow of the Great Hall at Stirling Castle |
| `golden-rubble` | Rough golden limestone in rounded rubble |
| `golden-stone` | Smooth golden brown sandstone blocks, darker in places |
| `granite` | Grey granite in courses, darkened by the weather |
| `granite-courses` | Pale grey granite in courses |
| `granite-rubble` | Rough granite of all sizes, grey and buff with lichen, in wide joints of lime mortar |
| `grass` | Rough grass, for a roof or a bank |
| `gravel` | Rolled gravel of a path, greyish brown |
| `gravestone` | Grey-green stone in one piece, worn and spotted with lichen |
| `green-bronze` | Bronze that has turned green in the weather |
| `green-lead` | Old sheet metal roofing, weathered to pale green |
| `green-paint` | Dark green paint |
| `green-panels` | Smooth panels of bright blue-green |
| `green-slate` | Grey-green roof slates |
| `grey-boards` | Upright boards of bare wood that has weathered to grey |
| `grey-bronze` | Bronze weathered to a dark grey |
| `grey-flint` | Flint walls: dark and grey nodules in pale mortar |
| `grey-green-bronze` | Bronze with a grey-green skin, as on an old statue |
| `grey-paint` | Wood or iron painted a dark blue grey |
| `grey-sandstone` | Grey sandstone blocks, weathered, such as an old bridge |
| `grinshill-stone` | Smooth, greyish brown sandstone in large blocks, weathered, such as Grinshill stone |
| `hedge` | Clipped hedge |
| `iron` | Painted iron |
| `laburnum-flowers` | Laburnum leaves and hanging yellow flowers, with gaps that let the light through |
| `larch-boards` | Warm orange-brown timber boards, such as larch or cedar |
| `lattice-window` | Dark glass in small diamond panes, held by lead and iron bars |
| `lead` | Sheet lead roofing |
| `leaded-panes` | Dark window of small square panes held in lead |
| `leaded-window` | Leaded church window. Stretched once over the opening |
| `lichened-coping` | Pinkish grey coping stones with pale lichen |
| `lichened-sandstone` | Warm brown sandstone with lichen and moss, in pieces too large to show a joint |
| `lichened-sarsen` | Sarsen under a thick, dark crust of lichen, such as the tops of the great stones of Stonehenge |
| `lichened-stone` | Grey-green stone blocks, stained and grown with lichen |
| `limestone-rubble` | Small worn blocks of cream limestone, no two the same size |
| `limewashed-brick` | Old brick with worn white limewash on it |
| `long-grass` | A tuft of long green grass, for a flat shape that stands up. Stretched once over it |
| `loose-leaves` | Leaves with gaps between them, for the edge of a hedge or shrub |
| `louvres` | Dark louvres, for bell openings |
| `marble` | White marble that has been outdoors, for a statue or a fountain |
| `maroon-paint` | Dark red painted timber |
| `mixed-sandstone` | Brownish red and grey sandstone blocks, mixed together and weathered |
| `mixed-stone` | Worn sandstone blocks in brown, grey and pink, no two the same, as in a ruined town house |
| `mossy-clay-tile` | Old brown clay tiles with green moss |
| `navy-door` | Dark blue panelled door. Stretched once over the opening |
| `ochre-limewash` | Limewash in a deep ochre, as on Cowane's Hospital in Stirling |
| `old-brick` | Old dark red and brown brick with pale mortar |
| `old-clay-tile` | Dark brown clay tiles, old and weathered, with some redder ones |
| `old-plaster` | Old plaster under many coats of limewash, uneven, patched and dirty in places |
| `old-red-brick` | Small old bricks in faded orange-red, sooty and uneven, with pale mortar |
| `old-rubble` | Rough old stones of many colours, pink, grey and buff, laid in no even rows, as in St Margaret's Chapel at Edinburgh |
| `orange-brick` | Orange-red brick in thin courses with pale mortar |
| `orange-lichen` | Bright orange lichen, for patches on a wall or roof |
| `pale-blue-paint` | Pale blue painted iron |
| `pale-blue-render` | Render painted a pale blue-grey |
| `pale-golden-stone` | Smooth golden sandstone, for the frames of windows and doors |
| `pale-granite` | Bare granite, pale grey with lichen, and without joints |
| `pale-gravel` | Fine pale gravel, for paths |
| `pale-green-paint` | Pale green paint on wood |
| `pale-lime-paint` | Pale yellowish green paint on a plastered wall |
| `pale-pink-render` | Render painted a pale pink |
| `pale-sage-paint` | Pale grey green paint, as on Highland stations |
| `pale-setts` | Pale worn setts, close together, as in an old lane |
| `pale-tarmac` | Tarmac path, worn pale |
| `pale-thatch` | Straw thatch that is still golden |
| `pale-water` | Shallow water over a pale floor, as in a fountain |
| `patched-sandstone` | Large worn blocks of red and grey sandstone in patches, as in a church wall mended many times |
| `paving` | Stone paving |
| `pebbles` | Rounded pebbles set on edge in mortar, for paths |
| `pink-granite` | Polished pink granite, for monuments |
| `pink-limewash` | Limewash in the dusky pink of Argyll's Lodging in Stirling |
| `pink-rubble` | Weathered pinkish buff stone in thin courses, as in the barracks at Edinburgh Castle |
| `pink-sandstone` | Smooth brownish pink sandstone blocks, as round the gate of Edinburgh Castle |
| `pink-stone` | Blocks of pinkish brown and grey sandstone |
| `polished-metal` | Bare metal with a shine, such as an engraved plate. On the map it reflects the sky, and trees near the horizon |
| `portland-stone` | Portland stone or another pale grey limestone, in smooth blocks stained by rain |
| `ragstone` | Rough grey and buff stones of all sizes with wide joints, as in a medieval wall |
| `rail` | Steel rails, brown with rust |
| `red-brown-clay-tile` | Old red clay roof tiles that have weathered towards brown |
| `red-door` | Dark red panelled door. Stretched once over the opening |
| `red-limewash` | Brick painted all over with red limewash, so that its joints hardly show |
| `red-paint` | Red paint, for doors and carved arms |
| `red-sandstone` | Red sandstone blocks |
| `render` | Pale painted render |
| `rippled-sandstone` | Brown sandstone with a rippled bed and a little green, such as the Altar Stone at Stonehenge |
| `rock-faced-stone` | Rough, rock-faced stone |
| `rough-turf` | Dark, matted grass, for the ground under tufts of long grass |
| `rubble` | Grey and brown rubble with grey joints, as in the Highlands |
| `sage-paint` | Boards painted in a pale grey green, for doors and gates |
| `sarsen` | Pale grey sandstone in rough blocks, patched with dark lichen, such as the great stones of Stonehenge |
| `sash-window` | White sash window. Stretched once over the opening |
| `sea-turf` | Thin olive and straw-coloured grass on a rock in the sea, dried by the salt |
| `sedum` | A roof planted with sedum, between its green and its red seasons |
| `septaria-and-brick` | Rough lumps of brown septaria with broken courses of thin red Roman brick, as in Colchester Castle |
| `setts` | Dark grey stone setts, as in a Scottish street |
| `shadow` | Near black, for the inside of dark openings |
| `short-grass` | Grass that is grazed or mown, for a mound in a field |
| `silvered-timber` | Upright timber boards that the weather has turned grey |
| `sky-blue-paint` | Pale sky blue paint on iron, as on a river bridge |
| `slate` | Grey roof slates |
| `smooth-buff-stone` | Smooth buff sandstone without joints, for columns and mouldings |
| `sooty-rubble` | Rough brown and grey stones brought roughly to rows, with broad stains of soot and damp, as in the walls of Edinburgh Castle |
| `sooty-stone` | Sandstone blocks that smoke has turned nearly black |
| `speckled-granite` | Pale granite with black specks, for carving |
| `split-branches` | Split branches laid in a chequer pattern, as on rustic summerhouses |
| `stained-concrete` | Smooth concrete stained dark brown, such as the foot of an old repair |
| `stained-grey-stone` | Large grey sandstone blocks with dark stains, moss and lichen, as on an old bridge |
| `stained-rubble` | Honey brown and buff stone in small worn blocks, patched and blackened with age |
| `station-green` | Pale grey green paint, as on Highland stations |
| `steetley-stone` | Cream limestone blocks |
| `still-water` | Still, dark water in the shade of trees, such as a stream in a wood |
| `stone` | Pale building stone in courses |
| `stone-slate` | Thick stone roof slates, grey brown and laid in wide courses |
| `tarmac` | Dark grey tarmac, as on roads and platforms |
| `tawny-stone` | Weathered sandstone in thin courses, buff, tawny and grey, block by block, as in the Chapel Royal at Stirling Castle |
| `teal-paint` | Deep blue green paint on iron, as on a garden pagoda |
| `thatch` | Straw thatch |
| `timber` | Weathered timber boards |
| `tracery-window` | Large church window with stone tracery. Stretched once over the opening |
| `tudor-brick` | Old dark red and brown brick with pale mortar, and faint diamonds of burnt bricks |
| `turquoise-paint` | Turquoise painted iron, as on a Victorian fountain |
| `verdigris` | Bronze or copper that has gone green in the weather, for statues and domes |
| `warm-cream-paint` | Warm cream paint on boards or rough plaster |
| `warm-granite` | Grey-brown granite in rough blocks, as on Tower Bridge |
| `warm-rubble` | Rough golden brown stones in uneven courses, as in the gatehouse of Edinburgh Castle |
| `weathered-clay-tile` | Clay roof tiles that have weathered from red to a dark red-brown |
| `weathered-concrete` | Old concrete with the marks of boards, stained and streaked with lime |
| `weathered-lead` | Old lead roofing, weathered to a greenish grey |
| `weathered-log` | A tree trunk without its bark, bleached by the weather |
| `weathered-sandstone` | Pinkish brown sandstone, worn and without joints |
| `weathered-slate` | Small pale slates, weathered grey-brown |
| `weathered-stone` | Old stone, stained and worn |
| `weathering-steel` | Steel left to rust to an even dark red-brown, as on the Treetop Walkway at Kew Gardens |
| `wet-rock` | Rock between the tides, dark with weed |
| `whinstone` | Rough brown and grey whinstone of all sizes, without courses, as in the walls of Stirling Castle |
| `white-door` | White door with a small pane of glass at the top. Stretched once over the opening |
| `white-paint` | White painted wood |
| `white-render` | Render painted white, a little weathered |
| `white-water` | Water falling over a weir or a waterfall |
| `whitewashed-brick` | Brick under old whitewash that has faded and worn thin |
| `wide-window` | Wide modern window in a white frame, with a small opening light. Stretched once over the opening |
| `window-bays` | The front of a concrete block, with a wide window in each bay |
| `window-glass` | One pane of window glass, with the sky in it. Stretched once over the opening |
| `worn-brick` | Old brown and red brick, weathered to one soft shade, with pale mortar |
| `worn-flags` | Large, worn paving stones of brown sandstone |
| `worn-flagstone` | Grey-brown flagstone, worn and without joints, for flags that are drawn one by one |
| `worn-grey-stone` | Worn grey sandstone in thin courses of long blocks, with a buff one here and there, as in the gatehouse of Stirling Castle |
| `worn-red-sandstone` | Worn, dark red-brown sandstone with fine joints |
| `worn-tarmac` | Tarmac worn to a pale grey, as on an old main road |
| `yellow-brick` | Yellow-brown London stock brick |
| `yellow-paint` | Yellow paint, as on a shop sign |
| `yew-hedge` | Clipped yew: fine and very dark |
| `york-stone` | Brown flagstones laid in rows, as in old London streets |

## Shared parts

Begin the file with `use <name.scad>`, and the module has its name with `_` for `-`.

| Name | What it is |
| --- | --- |
| `bench` | A plain wooden park bench, about 1.6 m long. Its front faces -y. |
| `field-gate` | A five-bar style wooden gate between two posts, 3.4 m apart. |
| `guidepost` | A wooden post with a sign. |
| `notice-board` | A wooden board on a post. |
| `picnic-table` | A wooden table with a bench along each side. |
| `post-box` | A red pillar box. |
| `stone-urn` | A stone urn about 1 m high, for terraces and parapets. |
