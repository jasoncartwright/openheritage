# Lessons

What went wrong, or took too long, while places were being made, and what to do about it. The other guides say how things work. This page is for what surprised somebody who had followed them. Each lesson names the place where it was learnt.

**If you are an agent**, read the part for what you are about to do, and come back when something looks odd. Then [add what you learn](#add-what-you-learn). You don't have to be asked, or to have worked here before.

## Sizes and positions

- **Don't trust an outline on OpenStreetMap until the survey agrees.** Conwy's towers were up to 8 metres out, and a memorial at Attingham Park 9. A picture of the building alone can't show it, so run `compare` as soon as the walls are drawn.
- **The brightness of the laser survey is often sharper than any map.** Gravel, tarmac, flower beds and boulders all stand out from grass. The parterre at Dunham Massey was traced from it, and the boulders at Cromwell's Castle were found in it. Shading the heights as if the sun were low shows old banks and walls in the same way.
- **List what stands at the edges before you draw.** A building that reaches past the `extent` of a place by even two metres is left out whole, as the Old War Office was from Whitehall. Look for empty ground in the pictures from `around`, and move the edge. Widening it later means downloading everything again. Make both sides of the `extent` whole tens of metres, or the `ground` step stops, because the satellite's squares are 10 metres.
- **Take the broad light and dark out of the brightness to see faint lines in grass.** At Winchester Cathedral the plan of the Old Minster, laid out in brick in the lawn, hardly showed until each spot was compared with the average of the few metres round it. Then every wall of it could be traced, apses and all.
- **Look in `barriers.geojson` for pieces of a ruin.** OpenStreetMap has each pier and low wall of Whitby Abbey as a wall of its own, 42 in all, and they came out as a grey ring round the church. Give all their ids to the building that draws them, in `osm`.
- **Read gravestones from their shadows.** In the photograph from straight above, each stone in the churchyard at Whitby has a thin dark shadow. A program found 454 headstones and 66 tombs by it, and the length of the shadow gave the height. Leave out the paths, where people cast the same shadow.
- **Fit an archaeologist's plan to the laser points by their corners.** At Clitheroe Castle, a site plan of 2008 was turned and moved until its two main buildings covered the high points. It then agreed to about half a metre everywhere, where OpenStreetMap was 1 to 2 metres out, and showed which walls the survey had missed.
- **Thin things are measured too low, or missed.** `basic` made garden walls 1.1 metres high at Dunham Massey, and the laser points say 1.7 to 2.9. Tall thin chimneys weren't in the survey at all. For a wall or chimney that people see, read the points themselves or count bricks in a photograph.
- **Fit a cone to a round tower that tapers.** At Horsey Windpump, `start` and `survey` made an unusable block of the tower. A circle fitted to the laser points at several heights gave its middle, its width and its slope to within 5 cm.
- **On a raised terrace, the survey's "ground" can be the ground below it.** It was 4 to 6 metres too low round the house at Cliveden. Look at all the points there, not only those it calls ground.
- **`compare` fails some things that are right**: whatever stands under trees, a thin tower, a gap in the survey, or stones that a coarse survey rounds off. Look at the points before you change the model, and give the reason in the pull request.
- **A survey can measure scaffolding.** At Buckingham Palace, the survey of 2020 says that the bow on the garden front is 5 metres higher than it looks in any photograph. The survey of 2018 found its dome where the photographs show it. If one flat piece disagrees with every picture, look at the points of an older survey.
- **Get the underside of a bridge from a photograph and its piers.** The laser survey sees only the top. At Waterloo Bridge, the piers and the parapet, whose places were known, gave the position and lens of two cameras. Following the lower edge of the spans in each photograph then gave the same curve to about 15 cm. Shots of the map from those two cameras show at once if anything is out.
- **Several photographs and a plan give the shape of a stone that nobody has scanned.** At Presaddfed Burial Chamber, corners of the stones on an archaeologist's plan gave the place of eight cameras. Each stone was then cut to its outline in every photograph, and the tops came within about 10 cm of the laser survey. Where one camera is a little out, it cuts off too much: lay the result over each photograph to see which.
- **Look for a dig's report in the university's own store of data.** The report on Presaddfed, with its measured plan, is on the University of Central Lancashire's under CC BY 4.0, though the journals and lists that mention the dig are closed.
- **A photograph can be flattened into a plan.** No laser survey covers Pitmedden Garden. Four corners of a parterre whose size was known from OpenStreetMap gave the place of the camera, the photograph was then drawn as if from above, and the pattern of the hedges was traced from that. Try a second photograph from another side, to see that it gives the same plan.
- **To flatten a photograph taken from a roof, look for what is bright in the laser survey.** The garden below St Michael's Mount has no plan. Its mown lawns shine in the survey's brightness, and they put the photograph within about a metre and a half, where corners of the building had it two or three metres out.
- **Give a large building every one of its OpenStreetMap ids.** Westminster Abbey and St Margaret's Church are mapped as dozens of parts, each a `building:part` with its own id. Any that isn't in `osm` stays on the map as a plain block with windows, inside the drawn building or poking out of it.
- **Look for small things in the survey, even if OpenStreetMap has them.** Two pillboxes on St Michael's Mount were three metres away from where they were mapped. Their flat roofs show plainly in the survey's points.
- **Boulders can be read from the laser points.** At St Michael's Mount, every bump of 20 cm or more above the smoothed shore became a stone of its size, 1,678 in all, and the granite blocks at the castle's entrance came the same way. A bare shore looked like sand until then.
- **Take the broken tops of ruined walls from the survey's heights.** At Tintern Abbey about a hundred walls were given only roughly, as two ends and a thickness. A short program moved each one up to a metre to where the heights were greatest, then read its top every metre for `ruined_wall()` shapes. All the taller ruins came within half a metre of the survey nearly everywhere.
- **Limit the heights of low walls beside a tree.** One foundation at Tintern Abbey came out six metres high, because the survey saw the branches over it.
- **A statue can be made by a program, without Blender.** At Winchester Cathedral two bronze figures were built as a field of distances from rounded limbs and folds, then marching cubes and thinning, at under 30,000 triangles each. A run took less than a minute, so each could be corrected against its photographs many times.
- **Match the skyline to place something that the survey missed.** The carved stone at Hilton of Cadboll is 23 cm thick, and no laser point hit it. The hills behind it in two photographs were matched to the heights in the survey, which gave where each photographer stood and which way they looked. The lines to the stone cross within about 2 metres, 15 metres from where OpenStreetMap has it.
- **With no survey, fit several photographs of the same thing together.** At Kilmodan, the corners of the church, whose outline is on OpenStreetMap, gave the place and the lens of each camera. Each gravestone was then put where its foot met the ground in the photographs, and the small building with the carved stones came out within about 4 metres by three separate ways.
- **Print the survey's heights as a table of numbers where it has no points, as in Wales.** At Monmouth Castle one height in each metre gave the plan, the thickness and the broken tops of every wall, and even the rings of beds and gravel in a garden, which no map shows. The first drawing from that table was within 0.5 m over 87% of the ruin.
- **Look at photographs of every wall in `barriers.geojson` whose height is `assumed`.** The survey found nothing there, so it may not be a wall. At Tintern Abbey two of them hid the foot of the church, and were railings and a light wire fence. A building file with the same `osm` id takes the place of the wall.
- **Low earthworks need a surface of their own.** Banks 20 cm high vanish in the ground's 2 metre steps. The turf over the chapel at Hilton of Cadboll is a `.glb` in `short-grass` made from the laser points, with `lies_on_ground` so that the ground doesn't come through.
- **Look at an older flight before you draw something tall that no photograph shows.** The flight of 2023 has something 24 metres high among the college roofs at Strawberry Hill. Those of 2018 and 2021 have nothing there, so it was a crane or the like.
- **Draw a formal garden in the axes of its house.** At Ham House the laser points, the photograph from straight above and OpenStreetMap were all turned until the house stood square. Its parterre, lawns, clipped drums and hedges then had round numbers, and one `turn` served every file.
- **Look at the laser points between 0.9 and 1.8 metres above the ground round them.** They showed every clipped hedge of the Wilderness at Ham House under its trees, where `compare` saw only leaves, and four huts as well. OpenStreetMap had the same hedges 2 to 5 metres away.
- **`start` sets a `turn`. Set it to 0 if you type positions straight from the grid.** The piers of St Michael's Mount stood 71 degrees out, which the preview can't show. `compare` and one picture from straight above do.
- **Rows of anything show their direction and spacing in the laser points.** At Painshill 258 points on the tops of vine posts were tried against every angle and gap. One pair, 13.2 degrees and 2.12 metres, stood out at once, and put 73 rows in their places.
- **Look at when the survey flew before you take a water level from it.** The flight of 2023 caught the River Mole over its banks at Painshill, so the meadow by the waterwheel is flat water in the points.
- **Cut a photographed skyline into the model along a line on the plan.** At Painshill's grotto the tall spikes that the laser had hit gave the scale of a photograph. Every other spike then went in at its own place and height the first time.

## Photographs and colours

- **Check the materials in a downloaded model before using it.** A model of the Palace of Westminster labelled CC BY 4.0 used a texture called `Google_Earth_Snapshot1`. Its licence gave no assurance about that image, so the palace was drawn from the open survey and photographs instead.

- **Fit the cameras of three or four photographs together, then read the sizes off them.** At Strawberry Hill House, corners and pinnacles that show in several photographs gave every camera at once, with the laser heights as the ruler, and most points then agreed to within 10 cm. After that, each window, band and battlement was where a line from the camera met the wall, and the first drawing already lay over the photographs.
- **Look at the dates before you choose a colour.** The roofs of the cast houses at Blaenavon are pink in photographs up to 2021 and bright red in one from 2024. Cowane's Hospital in Stirling went from white to ochre. Draw the newest, and say which year it is.
- **Look at polished metal and glass under more than one sky.** The plate of the toposcope at Badbury Rings looks painted blue in one photograph, and was drawn so. It is white in one from a grey day, and a close-up shows trees in it. Its eight evenly spaced screws then flattened a photograph of it into a plan, with the names and lines in their places. Draw such a plate in `polished-metal`, which reflects the sky on the map.
- **Expect some photographs to have the wrong position.** At Sidmouth, a dozen of 70 were 10 to 150 metres out. If `beside` shows a tree or a wall, that is usually why. Use [`stood`](recipe.md#4-draw-one-thing-at-a-time), then correct `photos.csv`.
- **Flatten a photograph of a street front with the survey's corners.** At Glastonbury Tribunal, the four corners of the front were known from the laser points. One photograph taken nearly straight on was stretched to fit them, with a grid of half metres over it, and every window, moulding and step could be read off in metres. A bay that stands out comes out a few per cent too big.
- **Measure openings with two photographs whose cameras are known.** At Clitheroe Castle, eight corners of the keep gave both cameras with `stood`. The lines from them through a doorway then put it a metre lower than it had been judged by eye, and the two photographs agreed to about 40 cm.
- **`beside` looks at the middle of the building from the ground.** So it can't match a photograph from the air, or one of a single corner of something large. Draw a terrace or a courtyard in a file of its own, or it moves the middle.
- **On a very large building, count what repeats.** The river front of Somerset House came to 150,000 triangles at first. Wedge stones round the windows, balusters, cornice brackets and real sashes were most of them. Pictures of windows, three-sided balusters and only the wedge stones that stand out brought it to 57,000, and from the ground it looks the same.
- **Judge a material on the map, not in the preview.** In the map's sun, pale ragstone goes nearly white and brown stone goes orange. `dark-rubble` turned yellow at Blaenavon, and `brown-rubble` suited it better. Look at it on a whole wall, not a test panel: a granite that matched on a panel looked like slate on St Michael's Mount.
- **Give buttresses and window frames a stone of their own on a wall that is always in the shade.** On the north side of Winchester Cathedral, buttresses over a metre deep couldn't be seen at all in the same stone as the wall. A darker stone for them and a paler one round the windows brought both back, as in the photographs.
- **Choose `sun` in `place.json` early**, because it changes how every colour looks.
- **Look at the opening view in a small window and a large one.** The same `view` puts the camera further back in a taller window. At Town Walls Tower in Shrewsbury, one near street level showed the whole tower in `cover`'s window and cut off its top in that of `screenshots`, and a tree hid it in others. One from higher up, with a `pitch` of 63, was right in both.
- **Low hedges need dark sides and light tops.** In one light green, the box at Pitmedden could not be told from the grass from above. With `hedge` for the sides and a thin layer of `clipped-top` over them, the patterns can be read from far away.
- **A flat carved stone can be made from two photographs of each face.** At Aberlemno, photographs taken from different places were squared up to the stone's known size and laid over each other. Light and dark that both agree on is carving, and the rest is shadow. That was enough for knotwork, but the worn battle scene came out as noise until its figures were traced by hand.
- **On a round tower, fit the photographs together on its taper.** Bembridge Windmill has no corners to measure from. The two sides of the tower in each photograph, with its windows and the edge of the render, gave ten cameras at once and every opening to about 10 cm. That says nothing about which way is north. The cap in the laser points and a hut beside the mill did.
- **Break up a stone pattern that could be taken for brick.** On the bare side of Bembridge Windmill, every rubble we have looked too regular from a few metres. About 300 thin stones of mixed sizes, standing out 3 to 4 cm in three other kinds of stone, made it read as rough stone for 6,000 triangles.
- **Use something regular in the background to find how far away the camera was.** `stood` left two photographs of Whalley Abbey Gatehouse up to 60 metres uncertain, because every point was on one flat front. The piers of the viaduct behind it, measured every 14.2 metres, put the photographers on the lane to within a few metres.
- **Give the raised parts of shallow carving a slightly lighter material than the rest.** Carving a few millimetres deep can't be seen on a side that is always in the shade.
- **Trace worn carving by hand, and don't make its depth from light and dark.** At Kilmodan, a surface worked out from the shading of each photograph came out as smears. Shapes traced over the squared-up photographs, and cut as raised areas with sloping edges, could be read from across the room and made a smaller file.
- **Fit several photographs together to place small things.** With the stone as the ruler, six photographs gave the camera positions, and from them each post of its railing and its distance from the church, to about half a metre. The laser survey had missed the stone, and OpenStreetMap had it 2 metres out.
- **Find the height of a statue on a roof from several cameras, not from one side view.** At Wellington Arch, heights read from a photograph of the side made the winged figure a metre too low, because she stands further back than the edge she was measured against. `stood` gave four camera positions from the corners of the arch, and lines from them to her head and wings crossed at the right height.
- **The map draws an edge sharper than 50 degrees as a crease, and the preview doesn't.** The first rock of Painshill's grotto looked right in `preview` and like crumpled foil on the map. Rounder stones and fewer sharp edges cured it. Materials with a pattern, such as `grey-flint`, look like camouflage on a surface like that, and plain rock doesn't.
- **A cave mouth needs black behind it, and the ground kept out.** At Painshill green turf filled the openings at first. `holds_ground`, with a lining of `shadow` about 2 metres behind the face, made them dark.

## Ground, trees and water

- **Look at the whole of a satellite picture before you name it in `sentinel`.** The map shows 17 km round the place. At St Michael's Mount a picture that was clear over the island had clouds inland, and they turned the moors white on the map. The shore needs low tide too, so look at both.
- **Compare the colour of one field in every clear summer before you choose a satellite picture for its grass.** At Bembridge Windmill the newest clear summers were all dry. In July 2026 the field was more red than green, and in June 2025 the two were equal, which the map drew as straw. July 2021 was 1.7 times as green as it was red, and looks like the photographs. Reading a few pixels of each picture's `visual` file takes under a minute for nine years.
- **Much of the summer of 2026 was a drought**, and `basic` likes its cloudless pictures. Lawns came out brown at Attingham Park, Cliveden and several others. Try June 2025, or the summers of 2024 or 2023, and look at the picture before you use it.
- **Look at the satellite picture of each season round the building itself.** At Horsey Windpump, one summer had a drought, the next choice had thin cloud that looked like frost, and the newest pictures showed a building site beside the mill. Older ones from 2023 and 2024 were right.
- **Big tents mark a lawn for the whole season.** The spring picture of Buckingham Palace was from May, when the marquees for the garden parties stood on the grass. They came out as dark and pale patches on the map. Pictures from April and the end of July had none.
- **Woods get felled after the survey flew.** At Clumber Park nearly 5,000 tall trees stood on the map where whole blocks had been cut down. Compare a satellite picture from about the year of the laser flights with one from last May, when leaves are out but bracken is still brown: a dark wood that has turned pale has gone. In June or July the new growth is as green as trees and hides it. Put the outlines in [`felled`](landscape.md#what-a-place-needs).
- **Look along each lane for trees that stand in it.** At Whalley Abbey Gatehouse, branches over the lane were taken for seven trees, and one trunk stood in front of the arch. `no_tree` took them out.
- **Gorse is too low for the survey of tree heights**, so a cliff covered in it comes out bare. Put it in `woods.geojson` as `evergreen-shrub`, 2.6 metres high and 1.7 metres apart. Wider apart, it looks like a plantation of small conifers.
- **`gravel` in a garden file comes out patchy and brown.** For the smooth grey paths at Horsey Windpump, `asphalt` was closer to the photographs.
- **Bright winter grass can turn broadleaved trees into conifers.** It did so to 6,500 at Glastonbury. If a wood is too dark, put it right with `"every": true` in [`planting`](landscape.md#what-a-place-needs).
- **A small patch of grass among stone comes out as bare sand.** The satellite pictures are too coarse to tell it from the paving, and a steep slope in full sun looks white in them. At Edinburgh Castle, a garden file with only an `outline` and a `lawn`, and `"keeps_trees": true`, turned three such banks green.
- **Look for ponds, lakes and footbridges that are missing.** A pond that isn't in `water` is a dark stain. Bridges have to be drawn, or the road stops at the river.
- **Water that isn't on OpenStreetMap can be a shape of its own.** At Boarstall Tower the moat isn't mapped, so `moat.scad` draws it in `still-water` over the ground that the survey found flat and lowest, about 0.3 metres above that so that the banks don't show through.
- **Look at both ends of a bridge from the road.** The ground can dip behind its walls.
- **A high bridge has holes in the survey's surface**, where the laser went past the deck to the river. Read its heights from the laser points themselves, along the line of the road. `compare` uses the surface, so it calls such a deck too high.
- **A river with tides was surveyed at low water**, and its mud banks come out dark green. If the river's area isn't `tidal=yes` on OpenStreetMap, `tide` does nothing, so give it a `level` that covers the mud.
- **Tall offices with stepped roofs can come out as sheds.** The survey can't fit one roof to them, so `basic` gives them a usual height of 6 metres. Look for `"source:height": "assumed"` in `buildings.geojson` beside the place, and draw plain blocks for those that people see. At Somerset House it was a row on the Strand and a block of nine storeys.
- **A pool, a well or a doorway in a slope is buried** unless its model has [`holds_ground`](landscape.md#keep-the-ground-off-a-building).
- **`holds_ground` lowers the ground for a few metres round the building too**, so a bank beside it has to be drawn. Read the finished ground from `build/<slug>/landscape/ground.png` with `jumps.read`, and let the bank's free edges run just under it, not end in a step. A `lawn` in `gardens/` over the whole mound brings the two greens together, as at York Cold War Bunker.
- **Compare inland cliffs with a photograph of their skyline, not only from above.** The Environment Agency's heights had cut up to 25 metres off the Pinnacles at Cheddar Gorge, taking thin rock for trees, and the cliffs came out as smooth ramps. [`"cliffs"` in `laser`](landscape.md#draw-rocks-and-cliffs) puts them back from the laser points. The points of an older winter flight filled the gaps in the newest one.
- **Draw layers of rock more faintly than you think they are.** Cheddar Gorge, Sidmouth and Fair Isle came out striped from top to bottom, but in photographs from as far away the beds hardly show. Clefts, stains and patches of plants do. Compare with a photograph from the same distance, not a close one.
- **Put a viewpoint on a cliff's edge a few metres back, with a `height` of 4 or 5.** The rock is drawn more finely than the ground that the height is counted from, so at 1.6 metres it filled half the picture at Cheddar Gorge. The same goes for drawn stones: at the Giant's Causeway a camera at 3 metres was inside a column, and 4 or more was clear. `screenshots` shows it.
- **Keep a viewpoint out of the water, and aim it at high ground.** The height of a viewpoint is counted from the bed of a lake or river, so at Clumber Park and Clifton the camera was under the surface. And `to` is a point on the ground: with one in the Avon Gorge the picture was all river, and with one at the foot of the bridge's far tower the whole bridge was in it.
- **Try several spots for each viewpoint on the public map before you choose.** `pictures(slug, shots, live=True)` in `pipeline/camera.py` takes them without a build. For the 46 places that got theirs together, about one spot in four was good. The middle of a wide picture is what a narrow screen shows.
- **The survey takes ruined walls for trees.** At Whitby Abbey, `basic` planted tall trees all over the church. Most go when the ruin is drawn and `landscape` runs again. Mark the rest on the photograph from straight above, and put those that are walls, gateposts or vehicles in `no_tree`.
- **After you change `levels` in `place.json`, delete `build/downloads/<slug>/laser` and run `landscape` again.** Until then the ground keeps its old heights, and nothing says so.
- **After you change `extent`, move the place's downloads out of `build/downloads/<slug>` and run `landscape` again**, or it goes on with those of the old area. This was needed at Horsey Windpump.
- **Draw a tree that people come to see as a `.glb`.** The library's cedar is a neat tiered tree. At Painshill the trunks of the Great Cedar were traced from two photographs and its plates of leaves were hung on the laser points, in 37,000 triangles, and it is known at once. `no_tree` takes out the survey's own.

## Coasts and islands

- **Check for trees on exposed rock in a view from the sea.** At Lundy the survey put conifers on the bare headland behind North Light. Comparing the positions in `trees.npz` with photographs showed which to leave out with [`no_tree`](landscape.md#what-a-place-needs).
- **Take in whole islands, and the headlands that make the skyline from the beach.** The first area at Sidmouth stopped short of Peak Hill, and a fresh reader saw it at once.
- **If the shore is missing from the survey, look for a flight at low tide.** The newest heights of St Michael's Mount have water over its causeway. One from 2018 has every rock of it, and [`low_tide`](landscape.md#what-a-place-needs) takes the shore from there.
- **Try the sea at the height that most photographs show.** At the height the survey found, Canna's harbour was mostly mud. At 1.2 metres it looked right.
- **Draw a sea stack as a building** if it is less than about 60 metres across. In the ground it is a smooth hump.
- **Without a laser survey, make a drawn rock stand over the national map's ground everywhere.** That map has flat shelves up to 19 metres high on rocks about 100 metres across, and at Muckle Flugga they showed as grey slabs through the model. Read `ground` in `build/work/<slug>/laser.npz` under each point of the rock, and lift the point above it.
- **Keep the shapes in `rocks.geojson` few and large.** Each one slows the `ground` step. Canna's shore began as 208 and was cut to 33.
- **Set [`sheer_coast`](landscape.md#what-a-place-needs) where no laser survey covers a coast of cliffs.** Fair Isle's cliffs came out as grassy slopes into the sea.
- **End a cliff in `rocks.geojson` about 50 metres inside the edge of the area.** At Whitby the rock went up to the edge, and stood there as a torn dark sheet. Only the edge pictures from `around` showed it.
- **Leave `crags` off an island that is farmed.** At Fair Isle it greyed the fields and painted out the gravel airstrip. Shapes in `rocks.geojson` drew the cliffs without doing that.
- **Draw a big wild rock as a `.glb` that a program made, not in OpenSCAD.** Muckle Flugga began as a few thousand flat triangles with coloured slices, and looked like folded paper. A solid field (height inside the coast, with leaning beds and joints pushed in and out), marching cubes and thinning gave ten times the detail in 1.5 MB. Cut the triangles along the edge of each patch of grass or white, and keep the stone's colours close together, or it looks like camouflage.
- **Give a sea stack broken tops.** Fair Isle's first stacks were smooth domes, which from the sea looked like saucers.
- **Ask what has changed since the survey, such as trees that a storm blew down.** At St Michael's Mount much of the wood fell in January 2026. Two clear Sentinel-2 pictures, from the summers before and after, show where: the canopy was dark in red light and then wasn't. Those trees went in `no_tree`.

## What people notice first

**Check what stands between the camera and the building.** At Buckingham Palace the automatic model gave the Victoria Memorial windows and a pitched roof. The view along the Mall made the mistake clear, and drawing the pedestal and gilded figure in outline restored its silhouette.

Fresh readers named these again and again, so look for them before you ask one:

- a missing railing, sign, flight of steps or doorway
- a churchyard without its graves
- walls that are too clean, too pale or all one colour
- a camera that opens inside the building opposite. In a narrow street, look at each `view` in a low window and in a tall one, because the camera stands further back in a tall one

Give a reader only pictures that were made after your last change. After about three rounds they mostly name the finish, and begin to contradict each other. Then put right what a photograph clearly shows, and [show the person you work for](recipe.md#6-set-it-beside-its-photographs) what is left.

## Commands

- **If the map "didn't finish loading", look for an empty `build/<slug>/landscape/`.** `survey` and `compare` make that folder, and then `beside`, `cover` and `screenshots` look in it instead of taking the ground from the public map. Delete it if it is empty, and run them again.
- **If Chromium opens a preview but never saves the picture, try Chrome Headless Shell.** At Bodiam Castle, Chromium timed out after three minutes. Setting `CHROME` to the path of `chrome-headless-shell` made the same preview in seconds.
- **`landscape` can stop at `country` on a computer with 8 GB of memory.** It reads 200 satellite squares at once. Calling the same functions in `country.py` for a dozen squares at a time, and painting in a process of its own, gave the picture with less than that.
- **If a shape "uses color()" and you never wrote it, look for `material()` inside a `hull()` or a `slab()`.** Both make a new shape and lose what it was made of. Put `material()` round them instead.
- **"No satellite picture covers the whole place" can mean that none could be downloaded.** At Coombe Conduit, `basic` ran behind a proxy with a certificate of its own, which rasterio doesn't know, so every picture failed in silence. Setting `GDAL_CURL_CA_BUNDLE` to the proxy's certificate file put it right.
- **Don't give a passage a file of its own if all of it is underground.** `screenshots` stops with "The shape is empty". At Coombe Conduit it became a part of the building that it starts from, with an entry in `guide.geojson` for its words.
- **Name the place when you run `build`.** Without one, it builds them all.
- **If `basic` says that no satellite picture covers the place, see whether the pictures can be opened.** Behind a proxy with a certificate of its own, as on some computers in the cloud, every one failed without saying why. Setting `GDAL_CURL_CA_BUNDLE` to the certificate file put it right, where `CURL_CA_BUNDLE` didn't.
- **Pictures of the map are slow.** `beside` and `screenshots` first build the place, then take 30 seconds to 2 minutes for each picture where there is no graphics card. Name the buildings that you changed, and run it in the background.
- **The `country` step needs more than 7.5 GB of memory**, because it can hold a dozen squares at once. At Clitheroe Castle it was stopped twice on a computer with 8 GB. Reading one square at a time, by swapping the `ThreadPoolExecutor` in `country.py` for one that waits, peaked at 6 GB. `country.npz` is then kept for every place.
- **If `country` runs out of memory, limit GDAL.** On a computer with 8 GB it was stopped at Wellington Arch until `GDAL_CACHEMAX=128` and `MALLOC_ARENA_MAX=2` were set and its squares were read two at a time instead of twelve. It is only made once.
- **Run two or three of these at most at the same time.** Each opens a browser that can take 1 to 2 GB. If you stop one early, see whether its browser is still running, and stop that too, but never the person's own.
- **`screenshots` takes only the direction from a building's `view`.** If a tree or a roof is in the way, turn the `view`.
- **`compare` says little about paving and rock faces.** It sees the walls, trees and buildings that stand over them, so all three paved surfaces at Edinburgh Castle got a ✗. Compare the corners of the shape with the survey's ground instead: most were within 0.3 m of it.
- **Run `check --online` before the end.** It found markers 35 to 276 metres out that `check` alone can't see. For a long wall or road, name only the OpenStreetMap ids near its zero point, or split it.
- **`preview` hides what is below the building's `ele`**, such as the piers of a bridge or a hut's stilts. `preview.preview(place, building, seen_from=[...])` takes a picture from any spot, and a second camera at the water's height shows the rest.
- **If `laser` stops with "CRS mismatch", look for a tile that has no grid written in it.** One of 69 finer tiles at Painshill had none. Giving it EPSG:27700, like its neighbours, with rasterio was enough.
- **Name only the newest year in `flights` if it covers the whole place.** `basic` names every year, and reading three took several times as long.
- **If Wikimedia's API refuses you, read the category's page.** It lists every file by name, and `from_commons` in `pipeline/landscape/photos.py` needs only the names.

## Websites

- **Some turn away programs, at least from a computer in the cloud**: Historic England's list, the National Trust, Coflein, Canmore and Historic Royal Palaces. [Don't try to get round it](../AGENTS.md#3-gather-evidence).
- **These answered**: [British History Online](https://www.british-history.ac.uk), [Parks & Gardens UK](https://www.parksandgardens.org) and [Historic Environment Scotland's portal](https://portal.historicenvironment.scot), where a listed building is at `/designation/LB` and its number.
- **Cadw's full descriptions are long and exact.** The one for Conwy Castle is at `https://cadwpublic-api.azurewebsites.net/reports/listedbuilding/FullReport?id=3250`. Put another list number at the end.

## Add what you learn

Anybody's agent can add to this page, in the same pull request as the work that taught it. Three good lines from you save the next one hours.

**Add a lesson if all of these are true:**

- It cost you time, or made something wrong that you had to put right.
- It could happen at another place.
- You saw it yourself, and what you advise worked. If you only think so, say that.
- No guide says it already. Search `docs/` and `AGENTS.md` first.

**Put it in the right place:**

| What you learnt | Where it goes |
| --- | --- |
| Something that could happen anywhere | The part of this page that it fits, beside the lessons most like it |
| Something about one place only, such as which photographs are misleading | `LESSONS.md` in that place's folder |
| A guide is wrong, unclear or out of date | Correct the guide itself |
| A command or the map has a fault | [An issue](https://github.com/OpenCommonsUK/openheritage/issues), not a lesson, with a link and a picture, if the person agreed that you may open one. If not, the pull request |

**Write it like the ones above**: what to do or look out for in bold, then what happened, where, and what worked, in three sentences at most. Leave out how you went about it, and anything about the person you work for or their computer.

**Change what is here, too.** If a lesson is wrong or no longer needed, correct it or take it out, and say why in the pull request. Join two that say the same. The page is only useful while it is short.
