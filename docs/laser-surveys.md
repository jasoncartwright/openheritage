# Laser surveys

Where to find open laser surveys of the ground from the air, also called lidar, for any project and not only this one: what each covers, its licence, how to fetch it and where there is none. No account is needed unless it says so.

**If you are making a place here**, you don't have to fetch anything yourself. `basic` and `landscape <place> fetch` find the best survey they know and say how much of the place it covers. Read this page before you choose a place, to see what there will be to draw from, or when they find nothing.

The counts are from 31 December 2026, at the pin of each place in [our list](../data/places.geojson). Surveys are added all the time, so check again.

| | Best open survey | Heights every | Laser points | Our places with a height at the pin |
| --- | --- | --- | --- | --- |
| [England](#england) | Nearly all of it, 2017 to 2023 | 1 m | Yes | All 1,756, except about 3 |
| [Wales](#wales) | All of it, 2020 to 2023 | 1 m | No | 290 of 292 |
| [Scotland](#scotland) | Parts of it, 2011 to 2026 | 25 cm to 1 m | Mostly | 420 of 561 |
| [Northern Ireland](#northern-ireland) | The coast, and some valleys and towns, 2004 to 2021 | 12.5 cm to 1 m | Some | 125 of 242 |
| [Isle of Man, Jersey and Guernsey](#isle-of-man-jersey-and-guernsey) | None that we found | | | None of 68 |

In England and Wales the count is of places inside a tile, and a tile can have gaps. Elsewhere it is of heights that were read.

## Take ours first

For places in England, we have cut the best open survey out around each one, so there is nothing to search for and no big download. The place's own JSON says what there is and where, under `laser_survey`, and so does the `index.json` beside the files:

```sh
curl -s https://openheritage.uk/place/whitby-abbey.json | python3 -c 'import json, sys; print(json.dumps(json.load(sys.stdin).get("laser_survey"), indent=2))'
curl -fO https://files.openheritage.uk/place/whitby-abbey/laser/surface.tif
```

| File in `place/<slug>/laser/` | What it is |
| --- | --- |
| `ground.tif`, `surface.tif` | Heights every metre of the bare ground, and of the top of what stands on it. Buildings and trees are the second less the first |
| `fine-ground.tif`, `fine-surface.tif` | The same every 25 or 50 cm, for places where the Agency has flown that since 2010 |
| `points-<year>.laz` | What the laser measured that year. Walls, chimneys and how bright the ground is are only in here. There can be a later flight beside the national one, or two years that each have a part of the place |

- **The area** is the place and what is around it: about 250 metres around a house or a church, and up to 1 km around a large estate. `box` in `index.json` is its west, south, east and north on the British National Grid.
- **Look at `empty` first**, which is how much of a file has no heights. A later flight can also stop short of the edges.
- **To open them**: GDAL, QGIS and rasterio read the `.tif` files, and can take a part of one straight from its address. `laspy` reads the `.laz` files, after `pip install -r requirements-landscape.txt`. If it stops with `len(scales) (3) is not the same as the number of elements (13)`, as it did at Croxden Abbey with laspy 2.7.0, read the points from the Agency's own zip instead, which `landscape <slug> fetch` leaves in `build/downloads/<slug>/laser/`.
- **All of them** are listed in [laser.json](https://files.openheritage.uk/laser.json), and you can [look through the folders](https://browse.files.openheritage.uk/place/). The licence and credit are [England's](#england), below.

A place that was added since the copy was made has none yet. The rest of this page is for those, for a wider area, for older flights and for the other countries.

## Words

- **DTM** is the bare ground, and **DSM** is the top of whatever stands on it. The second less the first is how high a building or a tree is.
- **Points**, in `.laz` files, are what the laser measured. They show walls, chimneys and the brightness of the ground, which the heights leave out.
- Great Britain's files are on the British National Grid, `EPSG:27700`. Northern Ireland's are mostly on the old Irish Grid, `EPSG:29902`. Heights are in metres above sea level.
- **A file can be there and be empty where you need it.** Read the height at your spot before you count on it.

## England

The Environment Agency flew the whole country in winter for its [National LIDAR Programme](https://www.data.gov.uk/dataset/f0db0249-f17b-4036-9e65-309148c97ce4/national-lidar-programme), and flies parts of it again when it needs to. It also has older flights, some of them every 50 cm, and flights of the coast at low tide.

- **Licence**: [Open Government Licence](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/). Credit: "© Environment Agency copyright and/or database right 2022. All rights reserved."
- **Look and download by hand**: [environment.data.gov.uk/survey](https://environment.data.gov.uk/survey)
- **By program**: send an outline in longitude and latitude, and get every file that touches it. Add `?subscription-key=public` to an address to download it.

  ```sh
  curl -s https://environment.data.gov.uk/tiles/collections/survey/search -H "Content-Type: application/geo+json" \
    -d '{"type":"Polygon","coordinates":[[[-1.07,53.26],[-1.05,53.26],[-1.05,53.27],[-1.07,53.27],[-1.07,53.26]]]}' |
    python3 -c 'import json, sys; [print(t["label"], t["uri"]) for t in json.load(sys.stdin)["results"] if "lidar" in t["label"]]'
  ```

  `lidar_composite_dtm` and `lidar_composite_first_return_dsm` are the newest heights put together. `national_lidar_programme_point_cloud` has the points.

**Gaps**: the national programme leaves out the Isles of Scilly and Lundy, which have flights of their own (`lidar_tiles_dtm`, `lidar_tiles_dsm` and `lidar_point_cloud`). There is a hole round RAF Fylingdales in the North York Moors, with Wade's Causeway in it. Lighthouses far out at sea, such as Eddystone and Wolf Rock, have nothing.

## Wales

The Welsh Government flew the whole country from 2020 to 2023. The points aren't published.

- **Licence**: Open Government Licence. Credit: "Contains Welsh Government information, licensed under the Open Government Licence v3.0"
- **Look and download by hand**: [LiDAR data download](https://datamap.gov.wales/maps/6969) on DataMapWales
- **By program**: ask for the tiles that touch a box, in metres on the British National Grid. Put `https://` in front of the links.

  ```sh
  curl -s "https://datamap.gov.wales/geoserver/ows?service=WFS&version=2.0.0&request=GetFeature&typeNames=geonode:welsh_government_lidar_tile_catalogue_2020_2023&outputFormat=application/json&srsName=EPSG:27700&bbox=278100,377100,278900,377900,EPSG:27700" |
    python3 -c 'import json, sys; [print(f["properties"]["dtm_link"], f["properties"]["dsm_link"]) for f in json.load(sys.stdin)["features"]]'
  ```

- **Older flights**, from 1998 on and some every 25 cm, are in [Natural Resources Wales' archive](https://datamap.gov.wales/layers/geonode:nrw_lidar_tile_catalogue_archive), under the same licence. The same request finds them, with `geonode:nrw_lidar_tile_catalogue_archive`. Credit: "Contains Natural Resources Wales information © Natural Resources Wales and Database Right. All rights Reserved." `fetch` doesn't read these.

**Gaps**: the lighthouses on the Smalls and Monkstone.

## Scotland

Many surveys, all in one public store, and none of them covers the whole country. The [national programme](https://blogs.gov.scot/digital/?p=5809) began in 2025 and means to by July 2027, with new blocks about every six months. On 31 December 2026 it had points for 7,182 squares of 1 km, about a tenth of the country, and heights for about 5,900 of them.

- **Look and download by hand**: [remotesensingdata.gov.scot](https://remotesensingdata.gov.scot/data#/map)
- **By program**: list the files whose names begin with a grid square, then put the store's address in front of a name to download it.

  ```sh
  curl -s "https://srsp-open-data.s3.eu-west-2.amazonaws.com/?list-type=2&prefix=lidar/national-lidar-programme/dtm/27700/gridded/NO64" | grep -o '<Key>[^<]*'
  ```

  `dtm`, `dsm` and `laz` are folders beside each other. A sheet's name is 1 km (`NO6441`), 5 km (`NT18NE`) or 10 km (`NO55`) across, depending on the survey. The whole store was about 3.4 TB in 77,000 files, so take only what you need.

| Folder in `lidar/` | Flown | What it covers | Licence |
| --- | --- | --- | --- |
| `national-lidar-programme` | From 2025 | Growing, block by block | Open |
| `coastal/coastal-2025-2026` | 2026 | Parts of the coast, at low tide | Open |
| `orkney-islands-council-23` | 2023 | Orkney | Open |
| `outer-hebrides/2019` | 2019 | Parts of the Outer Hebrides | Open |
| `phase-1`, `phase-3` to `phase-6` | From 2011 | River valleys, towns and much of the Central Belt and the south | Open |
| `phase-2` | 2012 to 2014 | 66 more areas | Heights are open. **The points forbid commercial use** |
| `hes/hes-2016` | 2016 | Kilmartin Glen, Iona, Inchmahome, Inchcolm, Holyrood Park and small islands | Open |
| `hes/hes-2017` | 2017 | Lochleven, Kilchurn, Craigmillar, Hermitage, Dunstaffnage and Inverlochy castles, and Bonawe | Open |
| `hes/hes-2017sp3` | 2017 | Skara Brae, Brodgar, Maeshowe and others in Orkney | Open |
| `hes/hes_2010`, `hes/hes-2010s10`, `hes/hes-2016-2017`, `hes/luing` | 2010 to 2020 | Stirling, Edinburgh, St Kilda, the Antonine Wall, Luing and others | **Forbids commercial use**, so it can't be used here |

"Open" is the Open Government Licence. The licences are from the portal's [own catalogue](https://api.remotesensing.data.gov.scot/search/collection/scotland-gov/*), which has the credit for each survey too, under `useConstraints`. [scotland.py](../pipeline/landscape/scotland.py) has the credits of those that `fetch` reads.

**Gaps**: 141 of our 561 places have no open survey at the pin. Among them are Fair Isle, Muckle Flugga, Mousa, St Kilda, Staffa, Calanais, Glenfinnan, Pitmedden, Tolquhon, Craigievar, Elgin Cathedral, Doune and Urquhart Castle. [Shetland's council](https://www.shetland.gov.uk/news/article/3950/aerial-lidar-survey-of-shetland-to-take-place-soon) has a survey planned that takes in Fair Isle and Foula, but nothing from it was in the store.

## Northern Ireland

There is no survey of the whole country, only these. All are under the Open Government Licence.

| Survey | What it covers | How to get it | `fetch` |
| --- | --- | --- | --- |
| [Coast, 2021](https://opendata-daerani.hub.arcgis.com/maps/a8cc7cc1603443139e41b9c6ef5b67f1) | The whole coast, from low tide to about 200 metres inland, with a photograph from the air | A cloud of points for Esri's viewer. [northern_ireland.py](../pipeline/landscape/northern_ireland.py) reads it | Reads it if `laser` in `place.json` is `{"survey": 2021}` |
| [River valleys and towns, 2004 to 2014](https://www.data.gov.uk/search?q=osni+lidar) | About 70 areas, such as Armagh, Derry, Downpatrick and Enniskillen. Many have the ground only | One zip for each area, up to 2.8 GB. [rivers.py](../pipeline/landscape/rivers.py) lists them, with the three below, and reads one tile without the rest | Yes |
| [Belfast, 2006](https://www.data.gov.uk/dataset/lidar-belfast-city-2006) | The city, every 50 cm | Four zips. Give the credit to Cyient Europe Ltd that its note asks for | Yes |
| [Lough Neagh, 2017](https://www.data.gov.uk/dataset/lidar-lough-neagh-environs-2017) | The land round the lough, every metre, with points | Zips by quarter | Its heights, not its points |
| Historic Environment Division, [2008](https://www.data.gov.uk/dataset/historic-environment-division-lidar-2008), [2009](https://www.data.gov.uk/dataset/historic-environment-division-lidar-2009), [2012](https://www.data.gov.uk/dataset/historic-environment-division-lidar), [2013](https://www.data.gov.uk/dataset/historic-environment-division-lidar-2013) and [2014](https://www.data.gov.uk/dataset/historic-environment-division-lidar-20141) | 39 ancient sites, mostly every 12.5 or 20 cm, such as Navan Fort, Dunluce, Devenish, Inch Abbey, Dundrum, Grey Abbey, Scrabo and Mount Stewart | One zip for each site | Yes |

**Gaps**: most of the country away from the coast and the rivers, such as the tops of the Mournes. The only open heights there are Land & Property Services', [every 10 metres](https://www.data.gov.uk/search?q=osni+10m+dtm), which show no buildings. In the survey of Ballyclare, which has Antrim and Templepatrick in it, 87 of the 112 files of the surface are cut short, so for most of it there is only the ground. Castle Balfour and the Grange standing stones are inside the outline of a survey, but it is empty there.

## Isle of Man, Jersey and Guernsey

We found no open laser survey of any of them, or of Alderney and Sark.

- **Isle of Man**: the government had the whole island flown in 2013, and [it is sold](https://lidarmag.com/2016/09/07/bluesky-publishes-first-online-3d-maps-of-isle-of-man) through Bluesky.
- **Jersey**: the government has a survey, but lends it only to [new businesses that sign an agreement](https://www.digital.je/initiatives/government-gis-data/). Its [open data site](https://opendata.gov.je) has none.
- **Guernsey, Alderney and Sark**: we found no mention of one.

## Smaller surveys

`fetch` reads none of these. They are mostly worth a look where cliffs have moved, or for a second date.

- **[Coastal monitoring programmes](https://coastalmonitoring.org/cco/)**: the coast of England and parts of Wales, flown again and again since 2004. Open Government Licence, with the credit in each file's details. Needs a free account.
- **[Tellus South West](https://doi.org/10.5285/e2a742df-3772-481a-97d6-0de5133f4812)**: Cornwall and Devon west of Exmouth, flown in summer 2013, every metre. Open Government Licence. Needs a free account.
- **[Archaeology Data Service](https://archaeologydataservice.ac.uk)**: single surveys, such as the New Forest, the Forest of Dean and Warton Crag. Each has its own licence, and many can't be used: [how to tell](sources.md#archaeologists-records).

## Before you use one that isn't here

- **Read the licence of the survey itself**, not only of the website. Two in the same folder can differ. "Non-commercial" and "research only" can't be used here.
- **Say where it came from.** In a place here, name it in `datapackage.json` with its licence and credit, as [the sources page](sources.md) says.
- **`fetch` can use your own files**: put the GeoTIFFs in the folders that the top of [fetch.py](../pipeline/landscape/fetch.py) explains.
- **[Add it to this page](lessons.md#add-what-you-learn)**, with the date that you looked.
