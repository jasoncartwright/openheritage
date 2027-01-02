# OpenHeritage

Open 3D models of the heritage places of the United Kingdom, that anyone can improve.

Every place looked after by the main heritage bodies is in one list, [data/places.geojson](data/places.geojson). [Which places are in the list](docs/places.md) says what else can go in. Some have 3D models. [Clumber Park](data/models/places/clumber-park) is the first.

## Help out

- **Seen a mistake?** [Open an issue](../../issues/new/choose). You don't need to know how any of this works.
- **Want to fix or add something?** Read [CONTRIBUTING.md](CONTRIBUTING.md).
- **Using an AI agent?** Point it at [AGENTS.md](AGENTS.md), which has every step.

## What is where

| Folder | What it holds |
| --- | --- |
| [data/sources.json](data/sources.json) | Sources that many places use, with their licences and credits |
| [data/places.geojson](data/places.geojson) | Every place, one line each: name, who looks after it, where it is |
| [data/organisations.json](data/organisations.json) | The bodies that look after them |
| [data/models/places/](data/models/places) | A folder for each place that has models, with a file for each important building |
| [data/models/shared/](data/models/shared) | Materials, plants and small parts that every place can use |
| [schemas/](schemas) | A JSON Schema for every kind of file |
| [pipeline/](pipeline) | The Python that checks the files and turns them into 3D |
| [site/public/](site/public) | The map, and the page that previews a model |
| [site/worker/](site/worker) | The part of [openheritage.uk](https://openheritage.uk) that runs on Cloudflare |
| [docs/](docs) | [Shapes](docs/openscad.md), [file formats](docs/formats.md), [sources](docs/sources.md), [landscape](docs/landscape.md), [laser surveys](docs/laser-surveys.md), [photographs from the air](docs/aerial-photos.md), [satellite pictures](docs/satellite.md), [lessons](docs/lessons.md) and [reviewing](docs/reviewing.md) |

To use the data in a map or program of your own, read [openheritage.uk/data](https://openheritage.uk/data). AI assistants can ask for it at `https://openheritage.uk/mcp`, and [that page says how to connect one](https://openheritage.uk/data#mcp).

Finished models are built from these files after every merge and are never kept here. [docs/publishing.md](docs/publishing.md) says how.

## Try it

You need Python 3.12 or newer, and Chrome for the pictures.

```sh
pip install -r requirements.txt
python3 -m pipeline check
python3 -m pipeline preview clumber-park chapel
```

The last command makes a page you can open to turn the chapel round, and a picture of it from four sides.

The whole map runs on your computer too, with `python3 -m pipeline map clumber-park`. First it needs the ground, trees and photographs, which [take a few GB of downloads to make](docs/landscape.md). You don't need it to make or improve a model.

## Licences

- **Code and schemas:** [MIT](LICENSE)
- **Everything in data/:** [Open Database License 1.0](data/LICENSE.md). Use it for anything, credit OpenHeritage contributors with a link to [the sources](https://openheritage.uk/sources), and share improvements to the data the same way.
- **Scans by other people**, which building files name under `scan`, and the pictures of the ground that came with them keep their own licences. Each place's `datapackage.json` says whose they are. See [docs/scans.md](docs/scans.md).
- **The organisations' icons** in [site/public/img/logos/](site/public/img/logos) are their own logos and aren't covered by either licence. See [docs/logos.md](docs/logos.md).
- **The icons of AI agents and models** in [site/public/img/agents/](site/public/img/agents) are their makers' logos, as drawn by [Lobe Icons](https://github.com/lobehub/lobe-icons). See [docs/logos.md](docs/logos.md#agents-and-models).
- **Photographs** aren't kept here. Each one listed in a `photos.csv` has its own licence and credit.

The way contributing works here is modelled on [OpenCities](https://github.com/william-wei-zhu/opencities).
