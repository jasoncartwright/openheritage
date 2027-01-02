# Making a place, from start to finish

This is for a person or an AI agent who makes a whole place alone. [AGENTS.md](../AGENTS.md) has the rules and says how each file works. This page says what to do in which order, and when it is good enough. One place is one pull request. **It is better to be complete than quick**: nobody is waiting, so don't send something half right to save time. Save it by [not making the place bigger than it needs to be](#how-big-a-place-is). Do [Before you start](../AGENTS.md#before-you-start) and [Set up](../AGENTS.md#set-up) first, and read [the lessons](lessons.md) from other places.

## Two versions

| | Basic | Full |
| --- | --- | --- |
| Ground, trees, water and paths | Yes, from surveys and maps | The same |
| Ordinary buildings and walls | Measured by laser, with usual windows and doors | The same |
| What people come to see | A plain block, or nothing | Drawn by hand from photographs and the survey |
| Guide, with a sentence or two on each thing | No | Yes |
| Photographs | No | Yes, each one looked at |
| Made by | `basic`, with nobody drawing | A person or an agent |

**Never call a basic version finished.** A ruin, a stone circle or a cross isn't in it at all, because maps and surveys don't show them as buildings.

## How big a place is

Large areas and long lists of buildings are what make a place slow and expensive to make, so choose both with care. This is for new places. Those already on the map stay as they are.

**The area is a judgement.** Take in the surroundings that add to the setting of the place itself. Anything beyond them is wasteful. For each side, ask what a visitor would miss if the map stopped sooner: if the answer is nothing, stop there.

- **What adds to it**: the ground that explains why the place is there, such as the gorge under a bridge or the moat and the slope below a castle, the way in, the streets or fields right beside it, and what fills the view from it close by.
- **What doesn't**: the rest of the town, housing estates, farmland that looks the same in every direction, and other places on our list that happen to be near. Those wait for their own turn. If one is inside the area anyway, leave it as `basic` made it, unless it is one of the things you draw.
- **Examples, not limits**: Clifton Suspension Bridge is 800 metres across, which holds the bridge, the gorge and the nearest streets. Conwy Castle is 1.9 kilometres, with the whole town and four other places on our list, and a new place like it should be much smaller. An estate or an island needs more, because the place itself is large.

**Draw up to six things by hand**, the ones people come for most. What stands round a thing, such as its railing, steps, sign or wall, is part of it and doesn't count separately. Draw more only if people come to see more, as at a large castle or estate.

Say in the place's issue, before you begin, how far you'll go and why, and what you'll draw. The person you work for can ask for more. **None of this limits photographs**: [use plenty](#3-choose-the-photographs).

## Work in passes

An agent reads its whole conversation again at every step, so one long conversation is slow and expensive. For a small place, split the work, and start each pass fresh with a note of one page that the pass before it wrote:

1. **Set up**: the basic version, the photographs, and `survey` to see that the main building stands in the right place.
2. **Draw** everything on the list, from the photographs and the survey.
3. **List the faults**, once, without correcting any. This is the pass that is worth a stronger model. `views` makes its pictures.
4. **Correct them**, take the pictures and write the description of the pull request.

## 1. Find out what is there

1. Read the place's line in `data/places.geojson`, its entry in the official list, and its organisation's page if you can open it.
2. Write down **what people come to see**. Choose [up to six things](#how-big-a-place-is), the ones people come for most, and leave everything else as `basic` made it. A small place has one. With each, list what stands round it, such as a railing, steps, a sign or a wall. At a small place those are half of what a visitor sees.
3. Look for somebody who measured it long ago. The [Royal Commissions' inventories](sources.md#old-surveys), county by county, often give the height, the thickness and the date of each part, and what the carving was before it wore away. Then look for [archaeologists' records](sources.md#archaeologists-records) of repairs and digs, which sometimes have measured drawings and close photographs.
4. For each, note its OpenStreetMap id, its list number, which open photographs show it and from which sides, and whether the survey covers it. [Laser surveys](laser-surveys.md) says what there is in each country, and where there is none.
5. **In England, take our copy of the laser survey.** It is [cut out around each place](laser-surveys.md#take-ours-first), with the points, and finer heights where there are any.
6. **In England, look for a photograph from straight above.** We have one for many places, and [Photographs from the air](aerial-photos.md) says how to get it. It shows the plan of a ruin, a roof or a garden better than anything else.
7. **Look at the place in the four seasons**, at `https://files.openheritage.uk/place/<slug>/satellite.jpg`. It shows which woods are bare in winter, and what is round the place. [Satellite pictures](satellite.md) says how to see more.
8. **Look for a scan** that somebody has made of the place or of one of the things on your list, and that has an open licence. The map can show it as it is, instead of a drawing. [Look for one first](scans.md#look-for-one-first) says how to search and what counts as open. Say in the place's issue what you found, even if it was nothing.
9. Correct the place's line first if it is wrong or an id is missing. Its Wikidata id, in `identifiers`, matters most, because `photos` uses it to find pictures that nobody gave a position. Give it `websites`, its page for visitors on the website of whoever runs it. The map links to it, and `check` asks for it. Write the address without `?ref=openheritage.uk`, because the site adds that to its links. If two organisations share a place, give both pages, with the one that lets people in first.

**Stop and ask** the person you work for, or in the place's issue, if the pin is somewhere else than the place, if sources disagree about what stands there today, or if there is no open photograph of the main thing.

## 2. Make the basic version

```sh
python3 -m pipeline basic <slug> --across 600 --walls stone --roof slate
python3 -m pipeline landscape <slug> --no-photos
python3 -m pipeline map <slug>
```

- `--across` is what a visitor would walk round, with some fields or streets around it. 400 is enough for a cross or a chapel, 600 to 800 for most castles and abbeys, and 1500 to 3000 for an estate. [Judge it for each place](#how-big-a-place-is), rather than leaving it at the 800 that you get without `--across`.
- **Keep the streets beside it.** If a place stands in a town or village or next to one, see that the area holds the nearest streets, with their ordinary buildings as `basic` measures them. A castle over an empty field looks wrong when a visitor knows that there is a town there. The rest of the town stays out, unless it adds to the place. In a place with more than 500 measured houses, or a few dozen office blocks, those outside the `core` are drawn plainly by themselves, so keep the core to what people come for.
- To run `basic` again, leave out `--across`. The area is in `place.json` by then, even if the first try stopped part of the way, such as when no OpenStreetMap server answered.
- `--roof` can be `slate`, `roof_tiles`, `thatch` or `lead`, and `--walls` can be `brick`, `stone`, `granite`, `plaster` or `wood`.
- Look at the map before you draw anything. See that the ground isn't stepped or torn, that the trees are where the pictures show them, and that streams and roads lie on the ground.
- See that the grass is the colour it is in photographs. `basic` can choose a day in a drought, when lawns and fields come out pink or straw-coloured, or one with haze, which is dark. Neither counts as cloud. To take another, change `sentinel` in `place.json`, delete `build/downloads/<slug>/satellite.npz` and run all of `landscape` again.
- **On a coast**:
  - Take the area far enough out that no cliff is cut off at its edge.
  - Choose satellite pictures taken at low tide as well as in a green season. `basic` looks only at cloud.
  - Leave an older survey out of `laser` where the cliffs have worn back since, even if it is a finer one.
  - Give each cliff its own `colour`, from a photograph taken on the beach. From above, a cliff in the sun is nearly white.
- Look for ordinary buildings that have the wrong kind of windows. A church gets the windows of a house until it is drawn. If it isn't on your list but would look wrong, `start` it, give it the right walls and roof, and leave out its windows and doors.

## 3. Choose the photographs

```sh
python3 -m pipeline photos <slug>
python3 -m pipeline landscape <slug> photos
```

**Start with ours.** `photos` takes those that openheritage.uk has of the place already, which arrive at once. For many places that is about 60, [chosen for drawing from](../AGENTS.md#choose-photographs), and you need no others. It asks Wikimedia Commons only if we have too few. So run it before you search for any yourself. Everything you leave in `photos.csv` shows on the place's page, so take out what doesn't belong there when you have finished drawing.

**Use plenty of photographs.** They show what the survey can't, and visitors see them on the place's page. `photos` chooses 12, or 40 for a well-known place. That is a start and not a limit: if there are more good ones, ask for more with [`photos.most`](../AGENTS.md#choose-photographs) in `place.json`. What you draw needs them most, from every side and close up.

Look at every one. Titles are often wrong. Take out those of somewhere else, those that show people closely, and those that say nothing, with `--without <id>`. Never run this for two places at the same time, because Wikimedia Commons refuses quick requests.

Those from Wikimedia can take an hour, so start it as soon as the photographs are chosen, and carry on. The map opens without them. Until they are here, draw a first version from the survey and from what has been written, but no windows, doors or carving. Those are nearly always wrong before you see a photograph.

If somebody else is getting the photographs for you, put `--no-photos` after every `landscape` that you run. Without it, `landscape` asks Wikimedia for any that aren't here. Copy those that arrive into `build/<slug>/photos/`.

## 4. Draw one thing at a time

For each thing on your list, with the most important first:

1. **Measure.** Write the sizes at the top of the `.scad` file, and where each came from. The survey sees the top of the tiles, so put the roof's outside there, not its timbers. If two surveys disagree, something may have changed between them: compare their dates before you believe either. An outline on OpenStreetMap can be 3 or 4 metres out, so for anything beside a road, see first where the brightness of the survey shows the road.
2. **Say what you expect**, before you look at a picture of your own model: how many windows, how high the ridge is beside the tower, which end is nearer the road.
3. **Draw it** with [the shape library](openscad.md). It has [windows](openscad.md#windows), [gables, dormers, porches, columns and railings](openscad.md#trim), [chimneys](openscad.md#chimneys), and [hedges and topiary](openscad.md#hedges-and-topiary) that need only their sizes and materials. `ruined_wall()` is for ruins, `rough_stone()` for standing stones, and a part that is `inside` or `underground` for rooms.
4. **Preview it**, and hold it beside two photographs from different sides. For at least one, compare it from where the photographer stood. `python3 -m pipeline review` sets the two side by side, for photographs that are in the building's `photos` and have a position in `photos.csv`. That shows whether it faces the right way. The survey can't, because a symmetrical building turned half round looks the same from above.
5. **Compare it**: `python3 -m pipeline compare <slug> <name>` sets it against the laser survey from above, and says where it is wrong.
6. **Correct it** until nothing that a photograph shows is plainly wrong. Admitting a fault doesn't excuse it. `evidence` is for what no photograph or source can tell you, and that is a guess.
7. **Link to what you used** in `how`, such as the photograph that each side was drawn from. [AGENTS.md](../AGENTS.md#5-say-how-you-know) says how.

Draw no more than the photographs show. A plain wall is better than windows that you made up.

- The ground on the map is a height every 2 metres, so a mound or a step that is smaller than about 5 metres across nearly disappears. Make it a part of the shape that stands on it.
- For walls and roofs that matter, fit your sizes to the laser points themselves. They are in `build/downloads/<slug>/laser/`, and `laspy` reads them.
- `carved-stone` and `carved-red-sandstone` have no joints. Use them for a cross, a font or anything else cut from one block.
- The position that a photograph gives can be 10 metres out. Don't move the camera by eye until the picture looks right, because that hides mistakes in the model. Find about ten points in the photograph that you know from the survey, such as the corners of a tower, and let `python3 -m pipeline stood <place> <building> <photo> <file>` work out from them where the camera stood, which way it looked and how wide its lens was. The file is a .csv like this, with a line for each point. `x`, `y` and `z` are metres in the building's own shape file, and `across` and `down` are pixels from the top left of the photograph in `build/<place>/photos/`:

  ```csv
  x,y,z,across,down
  -10.1,-2.6,15.6,127,31
  ```

  Choose points that are spread over the picture, at different heights and distances. If the position is give or take more than about 3 metres, add points that are much nearer or further away than the rest, because a long lens far away and a short one close by see nearly the same wall. If one point is far off when the rest fit, that is what's wrong, or you have read it wrongly. At Holy Trinity, this showed a gateway that was turned by 9 degrees. `--numbers` leaves out the picture, for while you put the points right. Put the position that it gives in `photos.csv`, so that `beside` stands there too.

### When something moves

A bridge that opens, or a wheel that turns, can have a button on the map that sets it going. [How to write that down](formats.md#what-moves) is in the page about formats. Most places won't have one.

- **Only what really moves or moved**, and where seeing it explains the place. Flags, smoke and passing cars don't belong.
- **Only with a source** for what moves, which way and how far. A hinge that you worked out from a photograph is a guess, so call it one in `evidence`. If nobody knows how it moved, leave it still and describe it in words.
- **Get it right standing still first.** Draw it at rest, as visitors usually find it. The laser survey and the photographs are then still right to compare it with.
- **Give each piece that moves a part of its own**, and leave out of it what stays still. Each is drawn by itself, so nothing is missing behind it when it has gone. The most is 30,000 triangles for all that moves in a building, and far fewer is better, because a phone works out every corner again many times a second.
- **Keep the words on the button short**, and say what it does: "Raise the bridge", not "Animate".
- **Look at it at rest, half way and at the other end**, from in front and from behind. Look for gaps, for pieces that go through each other, and for a tree in the way. Press it on a narrow screen too. Put the three pictures in the pull request.
- **Say if it no longer moves in life**, in the description.

If you need a material, a part or a format that doesn't exist, make it in a pull request of its own, and wait for it. That goes for a colour too, if the thing would look wrong at first sight without it.

## 5. Write the guide

Put everything that a visitor would look for in `guide.geojson` or in its building file, with a `group`. Write a sentence or two about each in your own words, from sources that you name. Set `view` so that the thing fills the picture and is seen from its best side. Then put the names in order in `guide` in `place.json`, as somebody would walk round. Start with what people come for, because the page lists the group of the first entry first: Landscape at the Giant's Causeway, Gardens at Clumber Park.

**The map opens on the broad place, and not on one thing in it.** Set the `view` in `place.json` so that somebody can tell at once what kind of place it is: a cove with its cliffs and the sea, a house in its park, a castle on its rock. That goes for a place where only one or two things are drawn too. Sennen to Penberth first opened on a capstan, and nobody could tell that it was a stretch of coast. The close view goes in the thing's own `view`. Where the place is one object, such as Merkland Cross, that object is what to open on.

### Choosing viewpoints

A viewpoint puts the visitor on a spot where people stop to look, as the symbol on an Ordnance Survey map does. It goes in `guide.geojson` with the group `Viewpoints`, after everything else in the guide, and [its `view` says where somebody stands and what they look at](formats.md#inside-the-files).

- **None is a good answer.** Add one only if the view is something people go there for. One to three is usual, and a large place can have more if each one is good.
- **Start from photographs.** If several people took the same view, that is the spot. `photos.csv` often says where they stood. Name the photograph in `photos`, and in `how` say how you found the spot.
- **It has to be somewhere a visitor can stand**, and say so in the description if it is only open at times, or only at low tide.
- **What it shows has to be drawn well**, near and far. If the best view is of something that is only a rough block, leave it out.
- **Look up where the top is cut off.** Without a `to_height` the picture looks at least 6 degrees down, and its top is only about 12 degrees above level, so something 20 m high has to be about 100 m away. Closer to, give a `to_height`: how high above the ground at `to` the middle of the picture should be. About half way up is usual, so that the foot and the top both show. Leave it out if the top shows without it, because a picture with less sky is better.
- **On a wall, a bridge or a tower**, give a `height` that is above it, because the height is from the ground. `check` says if the camera would be inside a building.
- **In a room**, such as one with carved stones, name the building in `inside`, and the map shows the room. Stand against the wall or in the doorway, because the picture is only about two thirds as high as the distance to what it shows. Give a `to_height` of about 1.
- **Look at each one yourself**, on a wide screen and a narrow one. A tree may stand in the way where the photograph has none. Moving a few metres usually helps. `screenshots` takes a picture from each.

## 6. Set it beside its photographs

Nothing before this step looks at what a visitor sees. `check` reads the files, and `compare` sees heights from above. The first three landmarks that were turned down had passed both: a cross in the wrong red without the railing round it, a tower in the wrong stone without its doorway, and a bridge that the guide described and nobody had drawn. Each fault could be seen in a photograph that the maker already had, and each maker had written it down and sent the place anyway.

```sh
python3 -m pipeline beside <slug>
```

This puts each photograph in `build/beside/<slug>/` with the map next to it, from where the photographer stood, with the ground and whatever is round the thing. If it shows the wrong side, correct the position in `photos.csv`. If nobody knows where a photograph was taken, work it out from what is behind the thing, and add it.

1. **Give the pictures and the words of the guide to a fresh reader**, a person or an agent who hasn't seen the model, your notes or your excuses. Ask these for each thing:
   - Is everything built that the words name on the map?
   - What does the photograph show that the map doesn't? Look for doorways, steps, railings, signs, and what stands beside it.
   - Is it the same stone and the same colour?
   - Is it the same shape: how tall for its width, how the walls lean, what the top is like?
   - Is the surface right, or is it too clean, too smooth or too regular?
   - Does it meet the ground as it does in the photograph?
   - What would somebody who knows the place complain of first?
2. **Ask for each fault to be called plain or small.** It is plain if somebody who has been there would see it within a few seconds: something is missing, in the wrong place, or of the wrong shape, colour or material. How finely a surface is drawn from close up is small. List those in the pull request.
3. **Put every plain fault right**, make the pictures again, and give them to another fresh reader. Don't say what you changed.
4. **Go on until a reader finds no plain fault.** If there still is one after four rounds, don't send the place. Ask the person you work for, and show them the pictures.

A difference that comes from the day, such as the weather, the season or a parked car, isn't a fault. Nor is something that no photograph shows.

## 7. Look at the whole place

The Mournes once went live with the sea standing as a wall a hundred metres high along the coast. Every landmark had been looked at, and nobody had looked at the shore behind them.

`landscape` now stops if the ground or the sea has a jump that can't be seen from space, or if a place on the coast has no sea. [Jumps in the ground](landscape.md#jumps-in-the-ground) says what to do about one. It only finds large ones, so look as well:

```sh
python3 -m pipeline around <slug>
```

This puts sheets of four pictures in `build/around/<slug>/`: the whole place from every side, each edge from outside, the view outwards from the middle, the coast from the sea and from the land, and the steepest ground. It lists what each picture shows.

1. **Look at every picture yourself.** Then give them to a fresh reader, as in step 6, with the list of what each one shows. Ask:
   - Is there a wall, a step, a pit or a spike in the ground or the water that couldn't be there?
   - Does the sea or a lake look like water from close to, lie flat, and meet the shore where it should?
   - Does anything float, sink into the ground or stand in the water?
   - Can you see where the drawn area ends, other than by its having no buildings and trees outside it?
   - Is any ground, water or cliff a colour that it wouldn't be?
   - What looks most wrong?
2. **Put every plain fault right, and look again** with another fresh reader, until one finds none. If the fault is in shared code, say so to whoever looks after it, and don't send the place before it is put right.
3. **Do the same again when it is live**, with `around <slug> --live`. That takes the pictures from the public site. If something is wrong there, say so at once.

## 8. See whether it is good enough

Every one of these has to be true:

- [ ] `python3 -m pipeline tidy` changes nothing, and `python3 -m pipeline check <slug> --online` says everything is fine.
- [ ] `python3 -m pipeline compare <slug>` has no ✗, or the pull request says why the survey is wrong, such as a tree over the roof or a building that is newer than the survey.
- [ ] You have read `build/review/report.html`, which `python3 -m pipeline review` makes, and nothing in it surprises you. It sets each model beside its photographs, and is what the reviewer gets.
- [ ] Everything inside the area [adds to the setting of the place](#how-big-a-place-is), and the pull request says why it is that size. If more than six things are drawn by hand, it says why.
- [ ] Everything on the list from step 1 is on the map, or the pull request says why it isn't.
- [ ] The last fresh reader of [the pictures beside the photographs](#6-set-it-beside-its-photographs) found no plain fault in anything that people come to see. A thing with no open photograph has its `details` called a guess.
- [ ] The last fresh reader of [the pictures of the whole place](#7-look-at-the-whole-place) found no plain fault in the ground, the water, the coast or the edges.
- [ ] Every building that was drawn faces the right way, seen on the map from where a photographer stood.
- [ ] Nothing is called `measured` that no survey covers.
- [ ] You looked at the map, not only the previews: the whole place, each entry in the guide from its `view`, one view from the ground, and one on a narrow screen. Nothing floats, sinks, flickers or stands in a road.
- [ ] `python3 -m pipeline cover <slug>` has taken the picture for the front page, `site/public/img/places/<slug>.webp`, from the finished map. You looked at it, and it shows what people come for. If the whole place doesn't, add the name of something in the guide, such as `cover clumber-park chapel`. A very small thing can still come out too small to see: then give it a nearer `view` in the guide.
- [ ] The pull request shows a screenshot of the whole place and one of each building that was drawn, from `python3 -m pipeline screenshots <slug>`, as they are now. You looked at every one.
- [ ] The pull request says [which agent, model and version made it](../AGENTS.md#open-the-pull-request), under "Built using".
- [ ] The link to the official website is there, and opens the page about this place.
- [ ] Nothing in the browser's console is an error.
- [ ] A visitor couldn't be misled. What has gone is in `former/`, and what is closed or on private land says so.

## 9. Send it

**If you changed anything that places share**, such as a material, a shape or the code of the map, send that first in a pull request of its own, and [look at every place on the public map](../AGENTS.md#change-something-shared) with it. A line about grass, written for one place, once stopped the buildings from being drawn in all of them.

Open one pull request with the place's name. Show [a screenshot of the whole place and one of each building](../AGENTS.md#open-the-pull-request), so that somebody can judge it without building it. Say what is drawn, what is guessed and what you left out, and add the best picture from `beside` for each main thing, with what the last reader said about it. Give the hours it took, and what had to be corrected after the first try, so that the next place goes better. If something you learnt could help at another place, [add it to the lessons](lessons.md#add-what-you-learn) in the same pull request.

[Open the pull request](../AGENTS.md#open-the-pull-request) says how to send it from a fork, and what happens then. Merging publishes it, with its ground, trees and photographs, in about 15 minutes. Then look at the public page, and run `around <slug> --live`.

**Don't ask anybody to merge a pull request that clashes.** Many people work here at the same time, so:

1. Bring the latest `main` into your branch, and run `tidy`, `check` and any tests of what changed again.
2. Push it, and wait until the checks on GitHub are green. Only then ask.
3. While it waits, look at it again whenever another pull request is merged. If it clashes, put that right without being asked.
