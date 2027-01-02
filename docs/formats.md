# File formats

Every file follows a published standard where there is one that fits. Each also has a [JSON Schema](../schemas), which is what the check uses.

| File | Follows | Schema |
| --- | --- | --- |
| `data/places.geojson` | [GeoJSON](https://datatracker.ietf.org/doc/html/rfc7946) | [places](../schemas/places.schema.json) |
| `data/organisations.json` | Our own, with [org-id.guide](https://org-id.guide) codes for the charity and company registers | [organisations](../schemas/organisations.schema.json) |
| `buildings/<name>.geojson` | GeoJSON and [OpenStreetMap tags](https://wiki.openstreetmap.org/wiki/Map_features), with `evidence`, and a `model` that says where its shape is, if it has one | [building](../schemas/building.schema.json), [model](../schemas/model.schema.json) |
| `buildings/<name>.scad`, `part.scad` | [OpenSCAD](https://openscad.org), with [our library](openscad.md) | None. The check draws it |
| `former/<name>.geojson` | The same, with what happened to it | [former-building](../schemas/former-building.schema.json) |
| `buildings.geojson` | GeoJSON and [Simple 3D Buildings](https://wiki.openstreetmap.org/wiki/Simple_3D_Buildings) tags | [buildings](../schemas/buildings.schema.json) |
| `barriers.geojson`, `furniture.geojson` | GeoJSON and OpenStreetMap tags | [barriers](../schemas/barriers.schema.json), [furniture](../schemas/furniture.schema.json) |
| `gardens/<name>.geojson` | GeoJSON, with our own names for beds and planting, and `evidence` | [garden](../schemas/garden.schema.json) |
| `rocks.geojson` | GeoJSON, with rocks named as in [INSPIRE's list](http://inspire.ec.europa.eu/codelist/LithologyValue), and `evidence` | [rocks](../schemas/rocks.schema.json) |
| `woods.geojson` | GeoJSON, with the plants of `data/models/shared/plants`, and `evidence` | [woods](../schemas/woods.schema.json) |
| `guide.geojson` | GeoJSON, with `evidence` as in a building file | [guide](../schemas/guide.schema.json) |
| `data/history.json` | Our own: what to say instead, or leave out, on the history page of a place, and how many tokens somebody used before pull requests said so | [history](../schemas/history.schema.json) |
| `data/sources.json` | Our own, with the same fields as a source in a Data Package | [sources](../schemas/sources.schema.json) |
| `datapackage.json` | [Data Package 2.0](https://datapackage.org) | [datapackage](../schemas/datapackage.schema.json) |
| `photos.csv`, `wildlife.csv`, `data/photos.csv` for places with no model, `data/videos.csv` and `data/aerial.csv` | CSV, with columns described in `datapackage.json`. Wildlife uses [Darwin Core](https://dwc.tdwg.org/terms/) names | [Table Schema](https://datapackage.org/standard/table-schema/) |
| `material.gltf`, `*.glb` | [glTF 2.0](https://registry.khronos.org/glTF/specs/2.0/glTF-2.0.html) | [material](../schemas/material.schema.json) |
| `plant.json` | Our own, with Darwin Core names | [plant](../schemas/plant.schema.json) |
| `place.json`, `part.json` | Our own | [place](../schemas/place.schema.json), [part](../schemas/part.schema.json) |

## Inside the files

- **Positions** are longitude then latitude (WGS 84), with up to eight decimal places.
- **Heights** in `ele` are metres above sea level. Everything else is metres above that.
- **Dates** use the [Extended Date/Time Format](https://www.loc.gov/standards/datetime/): `1889`, `1886/1889`, `1765~` for about 1765, `18XX` for some time in the 1800s, `[1100..1150]` for some time between the two, `0122` for AD 122 and `-2500~` for about 2500 BC. The format has a year 0, so an exact year BC is one less: 55 BC is `-0054`.
- **Licences** are [SPDX](https://spdx.org/licenses/) ids. `LicenseRef-per-photo` means that each photo has its own, and `facts-only` means that a source was read but nothing was copied.
- **Evidence** says how each thing is known: `measured`, `recorded`, `photographs`, `typical` or `guess`, and from which sources. If sources disagree, `others` holds the other answers.
- **Outlines** have one home each. If a building has a shape file, its outline is that shape seen from above, and `geometry` is only the shape's zero point. If it doesn't, `geometry` is the outline, or a point.
- **Photo ids** begin with where the photo is from: `commons-`, `geograph-`, `inaturalist-`, or `own-` for one that a contributor gave us.
- **Views** use MapLibre's names: `center`, `zoom`, `pitch` and `bearing`. The camera stands further back in a taller window.
- **Viewpoints** are the entries in `guide.geojson` with the group `Viewpoints`. Each is a point where somebody stands, and its `view` is of another kind: `from` is the same point again, `to` is what they look at, and `height` is how many metres their eyes are above the ground there, 1.6 if it isn't given. `to_height`, which most don't need, is how many metres above the ground at `to` the middle of the picture is, and the camera looks up if it has to. `inside` is for one in a room: the `id` of the building whose room it is, which the map then shows as "See inside" does. The camera is on that spot in every window. The published files give `group` and `view` for viewpoints only.
- **Ids of buildings** say which building a file is about. `osm` is its OpenStreetMap id, with semicolons between them if it is mapped as several things. A building that isn't mapped there has `openmap_local` instead, if `buildings.geojson` has a shape for it from Ordnance Survey's open map, such as `os-436777-322603`. `listing` holds official list entries, written the same way for all four nations: `NHLE 1045032`, `HES LB4715`, `Cadw 5959`, `Cadw PGW(Gm)78(CAE)` for a Welsh park or garden, and for Northern Ireland `NISMR ANT001:002` for a monument or `DfC HB26/50/001` for a listed building. OpenStreetMap has a well-used tag only for England's list, so we don't use its tags for these. `wikidata` is a Wikidata id.
- **Ids of places** are in one list, `identifiers`, in `data/places.geojson`: `{"scheme": "nhle", "id": "1201161", "type": "listed building"}`. `scheme` is `nhle`, `hes`, `cadw`, `nismr`, `dfc`, `wikidata` or `osm`. `type` is only for official lists, and only where the list says what kind of entry it is. An OpenStreetMap id is written `way/135475998`. The published files add a `url` to each one that has a lasting address, from [pipeline/identifiers.py](../pipeline/identifiers.py). In git, buildings, gardens and walks keep `osm`, `listing` and `wikidata`, because `osm` says which shape on the map they are, and can be several. The published JSON has `identifiers` for them too, where `scheme` can also be `openmap_local`.
- **Ids of organisations** are in the same kind of list in `data/organisations.json`: `{"scheme": "GB-CHC", "id": "205846"}`. `scheme` is `wikidata` or a register's code from [org-id.guide](https://org-id.guide): `GB-CHC`, `GB-SC` or `GB-NIC` for charities, and `GB-COH` for companies. Put a hyphen between the two to make an org-id, `GB-CHC-205846`. The published file adds a `url` to each: OpenCharities, OpenCompanies or Wikidata.
- **Ids of plants** are in the same kind of list in each `plant.json`: `{"scheme": "col", "id": "5527N"}`. `scheme` is `col` for the [Catalogue of Life](https://www.catalogueoflife.org), whose ids GBIF uses too, or `wikidata`. GBIF's older ids, which are only numbers, are no longer kept up to date, so don't use them. An id has to be for exactly the name in `scientificName`: `Taxus baccata 'Fastigiata'` doesn't get the id of `Taxus baccata`. If there are several names, as in `Quercus robur / petraea`, each id says which it is for in `name`. They are published in `/plants.json`, with a `url` added.
- **Names** are in English, or in the only language a place is known by. Its names in other languages go next to it in `other_names`, as a list for each language with the usual one first: `"other_names": {"ga": ["Clochán an Aifir", "Clochán na bhFomhórach"]}`. This is a [JSON-LD language map](https://www.w3.org/TR/json-ld11/#language-maps), and the codes are the same as in OpenStreetMap's `name:cy`: `cy` for Welsh, `ga` for Irish, `gd` for Scottish Gaelic, `kw` for Cornish, `gv` for Manx and `sco` for Scots. Only names that people use, from a source: "Castell y Waun" for Chirk Castle, and never a translation of our own. If the usual name is already in that language, as with Castell Coch, there is nothing to add. Both kinds of place get the tag `non-english name`: every place with `other_names`, and every place whose usual name is in another language, or has a phrase in one, such as Trwyn Du Lighthouse. A place name that is only spelled the English way, such as Glencoe, doesn't count by itself.
- **Tags** have to be true of the place itself, and a few need care. `roofless` is for a place whose main building still stands as walls but has lost all or most of its roof, and not for foundations or single fragments. `parliament` is for a place where a parliament or other national assembly sits, or once sat. `james bond` is for a place where one of the films was made, and it gets `film location` too. `river` and `lake` are two tags, and a place with both gets both. `lake` is for fresh water, lochs and loughs included. An inlet of the sea, such as Loch Fyne or Strangford Lough, is `coast`, and a canal is `canal`.
- **`part_of`** is the id of the bigger place in the list that a place stands inside. **`old_ids`** are ids that a place used to have.
- **A place that is drawn in the model of another** needs nothing here. Tower Bridge is in the Tower of London's model, and `python3 -m pipeline` finds that by itself, because the two have the same Wikidata or OpenStreetMap id. Its page then opens on that map, and the published list says so in `model_in`. If something in a place's guide is in the list too, give both the same id. If it is drawn in several pieces, put the ids on a feature for the whole of it in `guide.geojson`, as Conwy's town walls have. It has to be drawn properly to be in the guide, and not only as part of the skyline.
- **File names** are plain names, not ids, because ids change when a building is redrawn and many buildings don't have one.

## When a format changes

Every data file has a `format` number, which says which version of its layout it follows. Each kind of file counts for itself. A material keeps its number in `asset.extras`, where glTF puts extra fields. CSV files have no number, because `datapackage.json` describes their columns.

If a change would break old files, the number goes up and [pipeline/upgrade.py](../pipeline/upgrade.py) learns how to turn the old layout into the new one. After that, `python3 -m pipeline upgrade` rewrites every old file, including any you haven't sent yet. The check tells you when a file needs it.

New fields that can be left out don't break anything, so they don't change the number.

OpenSCAD files say which version of our library they use in their first line, `use <openheritage-1.scad>`. Old versions of the library stay in the repository, so old files keep working. OpenSCAD itself is fixed at one version in [pipeline/scad.py](../pipeline/scad.py), so every computer draws the same shape.

## What a build makes

`python3 -m pipeline build <place>` fills `build/<place>/` with what the map reads. Nothing in it is kept in git.

| File | What it holds |
| --- | --- |
| `page.json` | The guide, photographs, credits and position, with dates written in words |
| `pages.json` | The name, description and [schema.org](https://schema.org) data of each page, which `site/worker/index.js` puts in it. `site/worker/schema-org.js` adds what the list says about the place |
| `buildings.glb`, `former-buildings.glb` | The models, as glTF. [Clocks can be set](#clocks), and [what moves](#what-moves) is an animation |
| `scans.glb`, `scan-*.jpg` | [Scans by other people](scans.md), each under its own licence, and the pictures wrapped round them |
| `place.json`, `credits.json`, `*.geojson` | The [data files](data.md) that anyone can download |
| `map-model.json`, `map-model.bin` | The models again, as small as they go, for the map. The first has the names, what to say about each building and what the numbers mean. The second has [the triangles](#the-maps-own-copy-of-the-models) |
| `near-model.json`, `near-model.bin` | [A simpler copy](#the-copy-for-places-close-by), in the same form, which the maps of places close by show |
| `latest.json` | Which folder holds each kind of file. On the public map it also has [a version for each, and a fingerprint of what it was made from](publishing.md) |
| `landscape/` | The ground, trees, water and paths. Made by [`landscape`](landscape.md) |
| `photos/` | Small copies of the photographs, made the same way |

### The map's own copy of the models

`map-model.bin` is only for our map, which reads it with [site/public/js/mesh.js](../site/public/js/mesh.js). Anyone else should take the `.glb` files, which hold the same shapes in a standard format. It is made from the same source files on every build, so it can change whenever the map does. A glTF file of our kind would be several times as large, because it needs a separate mesh for each material of each building.

It has no header. `map-model.json` says how many `triangles` and `corners` there are. The file has, one after another:

1. **Three corners for each triangle**, as 32-bit numbers. Each says how many corners back it is from the next new one, so 0 is the next new one.
2. **Seven lists with a 16-bit number for each corner**: x, y, z, two for its place on the material's pattern, its feature (a place in `ids`) and its material (a place in `mats`, and after those in `pictures`). Each number is the difference from the one before, with 0, -1, 1, -2 and 2 written as 0, 1, 2, 3 and 4.

In every list, all the lowest bytes come first, then all the next. This makes long runs of zeros, which gzip squeezes to almost nothing.

`frames` has five numbers for each feature: its middle in metres from `origin`, how many steps of x, y and z there are in a metre, and how many of the pattern. A corner is kept once for all the triangles in one plane that meet there, and again for each side of a sharp edge.

### The copy for places close by

The map of a place also shows the buildings of other places whose edges are within a kilometre, such as Wellington Arch from Buckingham Palace. It would take too long to send all of them whole, so [pipeline/nearby.py](../pipeline/nearby.py) makes a simpler copy: corners within 40 cm of each other become one, and loose pieces under 70 cm are left out. Former buildings, rooms and scans aren't in it. `near-model.json` also has the place's `name`, `extent`, `frame` and `view`, and the `osm` ids of its buildings, so nothing else has to be read before it shows.

[site/public/js/beside.js](../site/public/js/beside.js) chooses which places to show. Nobody has to list them. Where two places have drawn the same building, the one that is open wins, and after that the nearer one. Each place's own ground, rivers and lakes show too, from its `landscape/` folder, cut off where the ground of the one that wins begins. Its trees and its sea don't. Its larger buildings have their names on the map too, from its `page.json`, and open at their own place.

### Clocks

The map turns the hands of clocks to the time in the United Kingdom, once a minute. That is for hands drawn with [`clock_hands()`](openscad.md#clock_hands), and all others stay as they are.

- **In `buildings.glb`** each hand is a node of its own, such as `elizabeth-tower/hour-hand-1`. Its zero point is the middle of the dial, and its `extras` have a `clock` with the `hand` (`hour` or `minute`), the time that it `shows` in the file, and the `axis` that it turns about, which points out of the dial. To move it on, turn it clockwise as seen from in front, which is a negative angle about that axis: 30 degrees an hour for the hour hand, and 6 a minute for the minute hand.
- **In `map-model.json`**, `clocks` has one entry for each dial: the features that are its `hour` and `minute` hands, the time that the hands are drawn at (`shows`), where its middle is (`at`, in metres from `origin`) and the way to its three o'clock (`three`, east and north). A place with no clock leaves it out.

### What moves

Something that moves in life, such as a bridge that opens, can move on the map too. It gets a button there, and nothing moves until somebody presses it. The building file says how, in `movements` in its `model`, beside `parts`:

```json
"movements": [
  {
    "id": "rotate",
    "button": "Rotate the wheel",
    "kind": "onwards",
    "seconds": 16,
    "real_seconds": 240,
    "moves": [
      {"part": "arms", "turn": {"at": [0, 0, 20], "axis": [0, 1, 0], "degrees": 180}},
      {"part": "gondola", "turn": {"at": [0, 0, 20], "axis": [0, 1, 0], "degrees": 180}, "itself": {"at": [0, 0, 32], "degrees": 0}}
    ]
  }
]
```

- **`kind`** is `there-and-back` for something with two ends, such as a bridge, a lift or a gate. It also needs `back`, the words on the button for the way back, such as "Lower the bridge". `onwards` is for something that goes on round, such as a wheel: each press takes it on by the same amount again. For several turns from one press, as of a windmill, give more than 360 `degrees`.
- **`seconds`** is how long it takes on the map, and `real_seconds` how long it takes in life. The map says how much faster it shows it.
- **`moves`** has one entry for each part that moves, and they all move together. A part is in one entry only, in all the movements of the building.
- **`turn`** is a turn about an axis: a point that the axis goes `at`, the way that it runs, and how many `degrees`. They go the same way round as `rotate(degrees, axis)` in OpenSCAD, so try it there first.
- **`itself`**, beside `turn`, is for a part that is carried round but doesn't turn with the rest. `at` is the part's own middle, and `degrees` is how far the part itself turns meanwhile, as seen from the ground. With 0 it stays level, like the gondola of a big wheel. A cog that rolls round one that stands still turns by the `degrees` of the `turn`, times 1 plus the teeth of the still one divided by its own.
- **`slide`**, instead of `turn`, is how far a part goes in a straight line, such as `[0, 0, 12]`.
- **Positions** are metres in the shape file, before the model's own `turn`.
- **How we know** what moves, which way and how far goes in the building's `evidence`, as `movement`.

[The recipe](recipe.md#when-something-moves) says when to add one and how to draw it. The build draws each of these parts by itself, and the rest of the building without them:

- **In `buildings.glb`** each is a node of its own, such as `tower-bridge/east-leaf`, whose zero point is what it turns about. Each movement is a [glTF animation](https://registry.khronos.org/glTF/specs/2.0/glTF-2.0.html#animations), such as `tower-bridge/open`, from rest to its other end. Its `extras` have the words on the button, the `kind` and the `real_seconds`.
- **In `map-model.json`**, `movements` has the same as the building file, with the building's id, the `feature` that each part is, and places in metres from `origin`. A place where nothing moves leaves it out.

[site/public/js/movements.js](../site/public/js/movements.js) moves them on the map and [pipeline/movements.py](../pipeline/movements.py) in the download, and a test sees that both do the same.

## Why shapes are in OpenSCAD

A building's shape has to be something that people and agents can write, that a reviewer can read line by line, and that still opens in 50 years. We [modelled the same chapel six times](https://github.com/OpenCommonsUK/openheritage/pull/12) in three formats to choose one.

- **Simple 3D Buildings** describes a building as blocks with roofs, and we use it for ordinary buildings. It can't describe a traceried window, a buttress or a spire.
- **glTF** can hold any shape, but only as thousands of triangles that nobody can read or correct in a pull request. We use it for finished models, for things that are carved, and for [scans by other people](scans.md).
- **A JSON format of our own** was the first choice. It looked as good, but the same chapel took about five times as much text, and only this repository could read it.
- **OpenSCAD** has been used since 2010, is free software and describes shapes in text, with names, loops and solid pieces that can be cut from each other.

An OpenSCAD file is a program, and anyone can send one. So we only run them in OpenSCAD's WebAssembly version, which can't see the computer it is on, with limits on time and memory. Everything we know about a building stays out of the shape file, in GeoJSON, so the facts don't depend on this choice. If OpenSCAD ever had to be replaced, it can write any file out as [plain shapes without loops or names](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/CSG_Export), for a script to convert.
