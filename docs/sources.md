# Sources

Anything used here has to have a licence that lets anyone use it for anything, change it and share it. Add every source to the place's `datapackage.json`, with its licence, the credit it asks for and the date you read it, in `accessed`.

Sources that many places use are in [data/sources.json](../data/sources.json) already, with their licence and credit. For one of those, this is enough:

```json
{"name": "historic-england-list", "used_for": "Listed buildings", "accessed": "2026-12-28"}
```

Anything else you give replaces what is there, such as a `path` to the exact page. When a second place needs a source, move it to `data/sources.json`.

The line along the bottom of the map credits OpenStreetMap and every source with an `on_map` name. Give one to a source that the picture of the ground is made from, such as a laser survey.

## Good open sources

[Laser surveys](laser-surveys.md) has more on those, for each country: what they cover, how to fetch them and where there are none.

| Source | Good for | Covers | Licence |
| --- | --- | --- | --- |
| [OpenStreetMap](https://www.openstreetmap.org/copyright) | Outlines, names, ids, paths | Everywhere | ODbL-1.0 |
| [National LIDAR Programme](https://environment.data.gov.uk/survey) | Heights and the shape of the ground | England | OGL-UK-3.0 |
| [Environment Agency's photographs from the air](https://environment.data.gov.uk/survey) | Plans of ruins, roofs, paths and gardens from straight above: [how to use them](aerial-photos.md) | Parts of England | OGL-UK-3.0 |
| [Sentinel-2 satellites](https://files.openheritage.uk/sources/sentinel-2/index.json) | Woods, fields, water and colours in each season, but not buildings. We keep a copy: [how to use it](satellite.md) | Everywhere | Copernicus terms, `LicenseRef-Copernicus` |
| [DataMapWales LiDAR](https://datamap.gov.wales) | Heights and the shape of the ground | Wales | OGL-UK-3.0 |
| [Scottish Remote Sensing Portal](https://remotesensingdata.gov.scot) | Heights and the shape of the ground | Parts of Scotland | OGL-UK-3.0 for most. Some of those flown for Historic Environment Scotland, and the points of phase 2, forbid commercial use: [which ones](laser-surveys.md#scotland) |
| [OSNI river surveys](https://www.data.gov.uk/search?q=osni+lidar) | Heights and the shape of the ground | Along rivers in Northern Ireland | OGL-UK-3.0 |
| [Belfast](https://www.data.gov.uk/dataset/lidar-belfast-city-2006), [Lough Neagh](https://www.data.gov.uk/dataset/lidar-lough-neagh-environs-2017) and [ancient sites](https://www.data.gov.uk/search?q=historic+environment+division+lidar) | Heights and the shape of the ground | Those parts of Northern Ireland | OGL-UK-3.0. Belfast's asks for a credit of its own |
| [OS Terrain 50](https://osdatahub.os.uk/downloads/open/Terrain50) | The shape of the ground where there is no laser survey, from heights every 50 metres and contours every 10 metres of height | Great Britain | OGL-UK-3.0 |
| [OS OpenMap Local](https://osdatahub.os.uk/downloads/open/OpenMapLocal) | Outlines of ordinary buildings that nobody has drawn on OpenStreetMap. `basic` uses it by itself | Great Britain | OGL-UK-3.0 |
| [National Heritage List for England](https://historicengland.org.uk/listing/the-list/) | Dates, list numbers and positions | England | OGL-UK-3.0 for the open data. Check the text of an entry before you copy any of it |
| [Cadw](https://cadw.gov.wales) and [Historic Environment Scotland](https://portal.historicenvironment.scot) records | Dates and list numbers | Wales and Scotland | OGL-UK-3.0 for the open data |
| [Wikimedia Commons](https://commons.wikimedia.org) | Photographs | Everywhere | Each photo has its own |
| [Geograph](https://www.geograph.org.uk) | Photographs. Don't download in bulk | Great Britain | CC-BY-SA-2.0 |
| [Archaeology Data Service](https://archaeologydataservice.ac.uk/data-catalogue/) | Measured drawings, building reports and photographs of details: [how to use it](#archaeologists-records) | Some places, most of them in England | Each collection has its own. Many can't be used |
| [Wellcome Collection](https://developers.wellcomecollection.org) | How a place used to look, in old photographs and prints: [how to use it](#old-pictures) | A few places | Each picture has its own. Most of the old ones are in the public domain |
| [London Public Realm Trees](https://data.london.gov.uk/dataset/london-public-realm-trees-2r45m) | What kind each tree is, one by one: [how to use it](landscape.md#how-trees-get-their-kind) | London's streets and parks | OGL-UK-3.0 |
| [Tree Species Map England](https://environment.data.gov.uk/dataset/0c7a4e86-5fb2-4e13-867b-3d24c332f257) | Which kinds are likely in a big wood. It was worked out from satellite pictures and is often wrong for one tree, so never record a kind from it | Woods in England | OGL-UK-3.0 |
| [Wikidata](https://www.wikidata.org) | Ids and facts | Everywhere | CC0-1.0 |
| [Openverse](https://openverse.org) | Nothing. It lists the same photographs as Wikimedia Commons, and asks AI agents to keep out | | |
| Your own photographs and measurements | Everything | Where you have been | Yours to give |

## Old surveys

Somebody has often measured a place already. Read these for the sizes, dates and materials of each part, and check whether anything has changed since. They are for facts only, unless the copyright has run out.

- **England**: the Royal Commission on Historical Monuments' inventories, many of them on [British History Online](https://www.british-history.ac.uk/search/series/rchme)
- **Scotland**: the Royal Commission's county inventories, from 1909 on, and the journals of local societies. Many are on the [Internet Archive](https://archive.org) as text
- **Wales**: the Royal Commission's county inventories, from 1911 on, and [Coflein](https://coflein.gov.uk)
- **Northern Ireland**: the [Historic Environment Division's records](https://www.communities-ni.gov.uk/topics/historic-environment)

Some websites ask AI agents to keep out, in `robots.txt`. If you are one, do as they ask, and use another source.

## Archaeologists' records

When a building is repaired or a trench is dug, the archaeologists' photographs, drawings and reports often go to the [Archaeology Data Service](https://archaeologydataservice.ac.uk). Look there once for each place, before you draw it. Most places have nothing: on 31 December 2026 we found collections that name 83 of the 2,919 places on our list.

1. **Search** [its catalogue](https://archaeologydataservice.ac.uk/data-catalogue/) for the place's name. If you can't run a web page, ask DataCite, which lists the same collections. This finds those with "Cleeve Abbey" in the title:

   ```sh
   curl -sG https://api.datacite.org/dois -d prefix=10.5284 -d 'page[size]=50' \
     --data-urlencode 'query=titles.title:"Cleeve Abbey" AND types.resourceTypeGeneral:Dataset'
   ```

2. **Read the licence on the collection's own page**, because DataCite's can be wrong. Many newer ones are CC BY 4.0, and some are under the Open Government Licence. Those can be used, with the credit. A collection under the service's own "Terms of Use and Access" is for research and teaching only, and some are "NC". Take no photographs, drawings or scans from those. If the page names no licence, the service's own terms apply.
3. **Look under Downloads** for:
   - **Measured drawings**, as `.dwg` or `.dxf`, such as [those of Cleeve Abbey](https://doi.org/10.5284/1138327).
   - **Reports**, which give dates, materials and what was altered.
   - **Photographs** of windows, stonework, roofs and rooms. Many show a trench, a repair or scaffolding, so few suit the place's page.
   - **Laser scans**. Those of [Westminster Abbey](https://doi.org/10.5284/1091253), [Wells Cathedral](https://doi.org/10.5284/1091219) and six other great churches were made to study the vaults, and show the inside. One bay is often over 100 MB, and a raw scan can be nearly 4 GB, so look at the size first.

Follow the collection's DOI to its page. Some older addresses on the site ask for a check that you are a person. If you are an agent and meet one, don't try to get round it.

## Old pictures

Old photographs and prints show a place before it was altered, repaired or lost. [Wellcome Collection](https://developers.wellcomecollection.org) has some of our places. Search it once when you draw how a place used to look. Most places have nothing: on 31 December 2026 we found pictures that can be used of 48 of the 2,919 places on our list. The best are 12 photographs of Stonehenge, from about 1880 and from 1901, when a leaning stone was put upright.

1. **Search** for the place's name. This finds only pictures with an open licence, and prints the title, the licence and the address of each:

   ```sh
   curl -sG https://api.wellcomecollection.org/catalogue/v2/images -d pageSize=100 \
     -d locations.license=pdm,cc-0,cc-by --data-urlencode 'query="Kildrummy Castle"' |
     python3 -c 'import json, sys
   for i in json.load(sys.stdin)["results"]:
       at = i["locations"][0]
       print(i["source"]["title"], at["license"]["id"], at["url"], sep="\n  ")'
   ```

   `pdm` is the public domain. Leave out that filter and you also get pictures that are in copyright (`inc`) or forbid commercial use (`cc-by-nc`), which can't be used. Try older names too: the Old Royal Naval College is under "Royal Naval Hospital, Greenwich".
2. **Get the picture** by changing `info.json` at the end of its address to `full/full/0/default.jpg`. The server asks programs to wait 30 seconds between pictures.
3. **Look at it beside a photograph of today.** Titles can be wrong: of 17 that we looked at, two showed another building. Engravers also moved things and made them grander, so take from a print what was there, not its size.
4. **Credit it** to "Wellcome Collection", with the maker and the date if the title gives them. In `datapackage.json`, `pdm` is `LicenseRef-public-domain`, `cc-0` is `CC0-1.0` and `cc-by` is `CC-BY-4.0`.

If you are an AI agent, use only those two addresses. Wellcome's main website asks some agents to keep out. Many of its pictures are on Wikimedia Commons too, but `photos` can miss them, because it goes mostly by where a photograph was taken.

## Reading without copying

You can read a book, a leaflet or a website and use the facts in it, written in your own words. Add it as a source with the licence `facts-only`. Don't copy sentences, drawings or plans.

## Never

- Google Maps, Google Earth, Street View, Bing Maps, Apple Maps, Mapbox or Esri imagery
- Ordnance Survey MasterMap or Digimap
- Photographs without an open licence, or with one that forbids commercial use (NC) or changes (ND)
- 3D models from other sites, unless their licence is open and you credit them

If you looked at a source and left it out, add it to `considered` in `datapackage.json` with the reason, so nobody has to check it again.
