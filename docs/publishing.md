# Publishing

Finished models are never kept in git. When a change is merged, [the Publish workflow](../.github/workflows/publish.yml) builds whatever it affects and puts it on Cloudflare R2, at files.openheritage.uk, where the map reads it. Nobody has to start anything.

## What happens after a merge

1. The workflow works out a fingerprint of everything that each place is made from. Those that the public map was made from are kept there, in each place's `latest.json`. Where the two are different, the place is out of date. `python3 -m pipeline waiting` shows the same list on any computer.
2. A place whose **models or data files** are out of date is checked, built and sent, which takes a minute or two.
3. A place whose **ground, trees or photographs** are out of date has those made first, which takes 5 to 15 minutes, or longer if it has many new photographs. Up to 15 places are made side by side. Its models wait, and everything goes at the same time, so that nobody sees a new garden on old grass. Each place is sent as soon as its own are made, and the lists of places once, after the last.
4. Only files that came out different are sent. Every file keeps one address, such as `https://files.openheritage.uk/place/clumber-park/photo/thumbs.json`. The [schemas](../schemas) are sent too, because every data file links to the one it follows.
5. `place/clumber-park/latest.json` is written last, with a new version for each kind of file and what it was made from. The map reads it first, so visitors see the change within a minute or so.
6. The workflow asks openheritage.uk for the place, as a visitor would, and fails if it doesn't get the new version.

Copies of files are kept in Cloudflare and in browsers for up to an hour. So that nobody gets some old files and some new ones, the map adds the version to the addresses it asks for, as in `thumbs.json?v=3b9eb4`. R2 takes no notice of it, but it means that a copy from before the change is never used. Anyone else can leave it off, and may get a file that is up to an hour old.

A map that somebody already has open could still mix the two until they reload it, because it fetches more of the ground as they move around.

## What a change affects

| A change to | Builds again |
| --- | --- |
| A place's files, its line in `data/places.geojson` or its part of `data/history.json` | That place |
| Its gardens, rocks, walks, area, settings, list of trees or measured buildings, or the shape or position of a building | Its ground and trees too |
| Which photographs it has | Its photographs too |
| A shared material, part or plant | The places whose files, or the code that draws, have its name in them, and those where the plant grows. A new one affects none |
| The shape library, or the code that `build` uses | The models of **every place** |
| The code in `pipeline/landscape/` | Nothing by itself. See below |
| Anything else, such as the preview, the check or a schema | Nothing |

Building the models of every place is shared out between up to ten computers, and each builds up to four at once. Shapes that OpenSCAD drew in earlier runs are kept in GitHub's cache for a month, each by everything it was drawn from, so only what is different is drawn again. Pull requests use them too, but only `main` can add to them. [pipeline/changed.py](../pipeline/changed.py) decides all of this, and the tests make each kind of change to see that it reaches what it should.

A pull request goes by the same rules. The check only looks at the places that it affects, or at all of them if it changes something they all use. It builds only those whose models would come out different, so a change to a schema or to the check itself builds nothing. If it changes the code that makes landscapes, the check also makes the smallest place's ground and trees from the start, or its photographs if that is the code that changed.

The check also opens maps in a browser, to see that they still work and that the buildings are drawn. It opens each place whose own files are different, with models that it has just built. If the code that draws the map is different, or the models of other places come out different, it also opens up to five of those. They are chosen so that between them they have every kind of thing that the map draws, such as a coast, a town, gardens and former buildings, and the place with the most to draw is always one of them. If the code is different, each is opened a second time with the files that are public now, because that code goes live before any place is built again. It is opened with new models only if they are made from anything that the public ones aren't. [pipeline/opens.py](../pipeline/opens.py) does this, and its pictures are kept with the run for a week. A change to only the other pages of the site opens none. To open every place, run `python3 -m pipeline opens`.

### After a change to the code that makes landscapes

Making every landscape again could take more than a day, once there are thousands, and would download a few GB for each place, so a change to that code leaves them as they are. The Publish workflow lists every place that was made by older code, in the summary of each run. To make some of them again, open the [Publish workflow](../../../actions/workflows/publish.yml), press "Run workflow" and type their names with spaces between, or `old` for all of them.

## When something goes wrong

The run is marked as failed, GitHub emails whoever merged the change, and the top of the run's page says which place it was and why. The other places are still sent. The place itself stays as it was, and stays out of date, so it is tried again by the next merge, by a run early every morning, or when somebody presses "Re-run failed jobs".

Merges can come as close together as you like. Only one job at a time sends models without a landscape, or the lists, and the others queue. Each does all that is out of date when its turn comes, so one that sees another still waiting leaves it to that one, and only the last does the work. Places with a new landscape don't queue for that, because each is sent by itself. Two runs never make the same place's landscape at once: the second waits, then looks whether there is anything left to do. Models that changed while a landscape was being sent go at the end of the second run. If a place's files change again before its models are sent, those are left to the run for that change. If a place changes again while its landscape is being made, the older one isn't sent.

If a run says that a place was sent but visitors don't get it, the files are on R2 and something between them and the visitor is wrong, so look at Cloudflare.

## The history of each place

`openheritage.uk/place/<slug>/history` lists every change to a place's model, and the same address with `.json` after it has the data. Nobody keeps it by hand. Each time a place is published, [pipeline/history.py](../pipeline/history.py) looks in git for what was merged since the last time and adds it:

- **A pull request that changed the place's files** says what is under "For its history page" in it, or its title if that is empty. If it says "Nothing.", or "Nothing that a visitor can see is different.", it is left out. Its screenshots are copied to `place/<slug>/history/`, because GitHub doesn't promise to keep them. Without any, the picture for the front page is used, if the same pull request made a new one.
- **What it was made with** is under "Built using" in the same pull request: the agent, each model with its version, under the agent that ran it, and the [number of tokens](../AGENTS.md#open-the-pull-request), or "By hand". Without any, the page says nothing about it. Only plain names of up to 60 letters are taken, and no more than five models. An agent that people call by several names, such as Codex and OpenAI Codex, gets one from `SAME_AGENT` in [pipeline/history.py](../pipeline/history.py), and words that don't say which it was, such as "An AI agent", are left out.
- **A change to something shared**, such as a material, is only listed if the models, or the ground and trees, came out different.

What an entry says is kept from then on, so editing a merged pull request changes nothing. To correct one or leave it out, add it to [data/history.json](../data/history.json) under the place, by its id in `history.json`, such as `pull-88`. `title` and `built_using` say something else instead, and `hidden` leaves it out. Leave out what nobody could see on the map.

For a pull request without a place history, put the contents of `built_using` under `other_pulls` in the same file, keyed by the pull request number, such as `"391"`. This corrects the contributors and agents pages. Check the full version against the original session for each model you correct.

## Photographs of places with no model yet

The page of a place that has no model shows the first five of its photographs. Nearly all have no more than that. Where there is much to see it can have up to 60, and then a button leads to all of them at `/place/<slug>/photos`. Make the first five as different from each other as you can. Rows there are full if there are 5, 9, 13 and so on. Lists show the first one small beside the place, or the picture of its model once it has one. [data/photos.csv](../data/photos.csv) lists them, best first, with who to credit. The pictures are too big for git, so they are left on GitHub in a commit that no branch has, which the list names, and publishing takes from there any that it hasn't sent yet. It never asks Wikimedia for them.

To add some:

1. Get small copies, as `<slug>/<id>.webp`, no larger than 960 pixels along the longer side. **Look at every one.** Titles are often wrong, and a good set shows different things, with the one that people would know the place by first.
2. Add their lines to `data/photos.csv`.
3. Commit and push that to your branch, then run `python3 -m pipeline list-photos <folder> <slugs> --send`. It makes an even smaller copy of each, leaves them on GitHub and writes the commit in the list. It needs write access.
4. Commit that too, and open a pull request. They show on the place's page within about ten minutes of being merged. GitHub doesn't promise to keep such a commit for ever, so if the merge has to wait for months, run step 3 again.

To take one down, remove its line and merge that. The picture stays at its address until somebody deletes it from the bucket.

Once a place has a model, it uses the `photos.csv` in its own folder, and its page is the map. [`photos`](../AGENTS.md#choose-photographs) puts the ones in this list there first. They are at the same address already, so nothing has to be downloaded again.

## Videos of places

The page of a place can also show videos: under its photographs, or in the map's panel if it is drawn in 3D. [data/videos.csv](../data/videos.csv) lists them, with who to credit. They play without sound, and nothing but a picture loads until somebody presses play. `files.openheritage.uk/place/<slug>/video/` has each one as `<id>.webm`, that picture as `<id>.webp`, and 24 stills in the video's own size, from `<id>-01.webp`, for whoever draws the place. The place's `.json` has all the addresses.

To add one, you need write access and [FFmpeg](https://ffmpeg.org/download.html):

1. Get a WebM copy no wider than 1920 pixels, as `<slug>/<id>.webm`. Wikimedia Commons makes one of most videos. Leave its sound in. If it is AV1, which most iPhones can't play, make it VP9. **Watch all of it**, and see that its licence was really given: many videos there were copied from YouTube, and the page says if somebody checked. If nobody did, leave it out, and also if it shows pictures that may be somebody else's.
2. Add its line to `data/videos.csv`. `cover` is the second that shows the place best. Give the place the tag `video` in `data/places.geojson` too.
3. Commit and push that to your branch, then run `python3 -m pipeline list-videos <folder> <slugs> --send`. It takes the sound out without touching the picture, makes the stills and leaves everything on GitHub, as `list-photos` does.
4. Commit the list again, and open a pull request.

A place drawn in the model of another, such as Glenfinnan Viaduct, has its own line, and they show when it is opened on the map.

## Photographs for whoever draws a place

`files.openheritage.uk/place/<slug>/photo/` can hold many more photographs of a place than its page shows. They were chosen by a program, nobody has looked at them, and they are for drawing from. `photos.csv` there lists them all, with addresses, credits and licences, and `shown` says which ones are on the page. Pages only show what `data/photos.csv` or the place's own `photos.csv` lists, so these stay off them.

There are too many for a pull request to list. To add some, you need write access:

1. Make a table with the columns of `data/photos.csv` without `commit`, and `rank`, a whole number that is lowest for the best. Put each picture in a folder, as `<id>`.
2. On a branch that is pushed, run `python3 -m pipeline for-agents --send <folder> <table>`. It makes small copies and sends them straight to their addresses. Then it leaves the table on GitHub, in a commit that no branch has, and says which. Send no more than about 2,000 at once.
3. Run the [Photographs for agents workflow](../../../actions/workflows/for-agents.yml) with that commit. It adds the lines to the `photos.csv` of each place. It stops before it writes anything if a picture isn't there, or if a line has a place that we don't have or a licence that we can't use. Then it counts every photograph that is at the public address, for the front page.

Sending needs `pip install cryptography` and a key, in `~/.config/openheritage-photo.key` as `<name>:<private half>`, an Ed25519 key in base64. The public half goes in `site/worker/upload.js` under the same name, and works once that is merged. Never share the private half. All that a key can do is add a small WebP picture to the photographs of a place that we have, or a photograph from straight above to one that has none. It can't replace or delete anything. To shut one out, take its line away.

## Photographs from straight above

`files.openheritage.uk/place/<slug>/aerial.tif` is a copy of one of the [Environment Agency's photographs](aerial-photos.md) with the place in the middle, and [data/aerial.csv](../data/aerial.csv) lists them. To add some:

1. Cut each from the Agency's files as a square, on the British National Grid and at its own resolution. Save it as a cloud-optimised GeoTIFF with JPEG at quality 85, as `<slug>.tif`, no larger than 40 MB.
2. Add their lines to `data/aerial.csv`, and open a pull request.
3. Once that is merged, run `python3 -m pipeline for-agents --aerial <folder>`, where the folder has a file for every line. It needs the same key as above, and leaves alone those that are there already.

To replace one, somebody has to delete it from the bucket first.

## The contributors

`openheritage.uk/contributors` ranks people by the places they added, then by their changes, and the same address with `.json` after it has the data. Nobody keeps it by hand. [pipeline/contributors.py](../pipeline/contributors.py) works it out from the start whenever the lists are sent, which is after each merge that publishes something and once a day:

- **A place** counts for whoever sent the pull request that added its `place.json`. The place's own page names them too, as "3D model by". Everybody who changed it later is in [its history](#the-history-of-each-place).
- **A change** is any pull request that was merged into `main`, also one that is only about the site. Commits without one don't count.
- **The models, the agents and the tokens** are what the pull requests say under "Built using", as for [the history of a place](#the-history-of-each-place), or what `data/history.json` says instead. Those that say nothing aren't guessed at, so both pages say how many changes a number is from if it isn't from all of them. For pull requests from before they began to say it, `people` in `data/history.json` can have one total for somebody. It is used in place of what those pull requests say about tokens. A change that two agents made counts for both, each with its own models, and its tokens are only in the person's total. Someone's most used model is the one in most of their changes. `openheritage.uk/contributors/agents` is made from the same file.
- **Bots** are left out, and so are the accounts in `AGENTS`, which GitHub counts as people.

It uses only names and pictures that GitHub shows everyone. The pictures are copied to `contributor/` on files.openheritage.uk, so that GitHub isn't told who looks at the page.

## What is being made

Whoever makes a place, maintainers too, opens one issue for it with [the form](../../../issues/new?template=making.yml). [The open ones](../../../issues?q=is%3Aopen+label%3Amaking) are the only list of what is being made, and the site links to them. The [Making workflow](../../../actions/workflows/making.yml) looks at them whenever one is opened or changed, and once a day. [pipeline/making.py](../pipeline/making.py) has the rules:

- **The labels `making` and `model`** come from the form. An issue opened without the form gets them if its title begins with "Making" and it is clear which place it is about.
- **Two weeks with no news** closes it, with a comment that says why. A comment from a person counts as news. So does an open pull request that mentions the issue, from whoever opened it. An issue that a maintainer opened has no time limit, so close it if the place is given up.
- **Merging** a pull request that says `Closes #` and the issue's number closes it.

`python3 -m pipeline making` prints what it would do and changes nothing.

When a place is on the map, what is left to put right goes in one issue called "Kinwarton Dovecote: what still looks wrong". Give it the labels [`improve model`](../../../issues?q=is%3Aopen+label%3A%22improve+model%22), `model` and `good first issue` by hand. `model` is also on the places that are still being made, so `improve model` is what tells the two apart. A fault in code or materials that every place shares gets an issue of its own, with `shared code` instead of `improve model` and `good first issue`.

## Undo a change

Revert the pull request. The place is made again as it was before, and sent. Files that are no longer made stay where they are until somebody deletes them.

## The ground, trees and photographs

These come from laser surveys and satellite pictures. The workflow downloads the source data, makes everything from the start and sends it, then deletes the downloads.

The same can be done on any computer with the key to the bucket, set as in [Setting it up](#setting-it-up):

```sh
pip install -r requirements-landscape.txt
python3 -m pipeline landscape clumber-park
python3 -m pipeline publish clumber-park --landscape
```

They have folders and versions of their own, so publishing only the models never touches them. A place appears on the map once its models, landscape and photographs have all been sent.

### OpenStreetMap

The free servers that answer questions about OpenStreetMap are often too busy, and making many places would be unfair on them. So we keep a copy of the data around every place, cut into squares, in `sources/openstreetmap/` on files.openheritage.uk. The [OpenStreetMap workflow](../../../actions/workflows/openstreetmap.yml) makes it from Geofabrik's file of the United Kingdom. Run it every few months, or after adding places. A place that the copy doesn't cover still uses the free servers.

To use an edit that you have just made on OpenStreetMap, run the workflow a day later, then run the Publish workflow with the place's name.

### Satellite pictures

We keep a copy of what the Sentinel-2 satellites saw of the whole United Kingdom, the Isle of Man and the Channel Islands, in spring, summer, autumn and winter, in `sources/sentinel-2/` on files.openheritage.uk. It is for whoever draws a place, and for anyone else. The [Sentinel-2 workflow](../../../actions/workflows/sentinel-2.yml) makes it with [pipeline/landscape/sentinel.py](../pipeline/landscape/sentinel.py), in 63 squares of about 100 km. Run it about once a year, or with the names of some squares to make only those again. All four seasons take about 95 GB.

- **Each square** begins with the clearest recent picture, and what is under cloud there comes from other clear days. In spring and summer it takes green days before dry ones.
- **`finish`** comes last. It makes `summer.vrt` and the others, which open the whole country as one picture, `index.json`, which lists the squares and the days they are from, and a picture of each place in the four seasons, which goes with the place's other files as `place/<slug>/satellite.jpg`. Run the workflow after adding places to get theirs.
- **The map isn't made from it.** A place's ground comes from the four pictures that its `sentinel` names, downloaded from where they are published.

### Laser surveys

We keep a copy of the Environment Agency's laser surveys, cut out around each place in England, in `place/<slug>/laser/` on files.openheritage.uk. It is for whoever draws a place, and [the guide](laser-surveys.md#take-ours-first) says what is in it. The [Laser surveys workflow](../../../actions/workflows/laser.yml) makes it with [pipeline/landscape/england.py](../pipeline/landscape/england.py). Run it with the names of new places after adding some, or with none for all of England, which takes several hours. The place's `.json` on the site has the addresses under `laser_survey` within an hour of their being sent, without publishing the place again.

- **How much is taken** comes from a place's official boundary, its outline on OpenStreetMap and the area of its model. If none of those is known, it goes by its tags. Half as much again as the place is across is kept around it, but at least 250 metres and at most 1 km.
- **If some places fail**, the rest are still sent, and the workflow says which to run again.
- **A few of the Agency's files are empty or damaged**, and the log names them. An older flight stands in for the points if there is one. If not, the place has fewer points or none.
- **The map isn't made from it.** `landscape` downloads the Agency's whole squares, as before.

## The site

[openheritage.uk](https://openheritage.uk) is a Cloudflare Worker. Cloudflare deploys it from `main` after each merge.

- **Files in `site/public/`** are served as they are.
- **[site/worker/index.js](../site/worker/index.js)** answers for everything else: the page of each place with a model, with its name and description filled in, and the [data files](data.md).
- **[site/worker/inside.js](../site/worker/inside.js)** puts the list of what is in a place in its page, for search engines, agents and anyone whose map doesn't load. The map's script then draws the same list with pictures. The words of both come from [site/public/js/guide.js](../site/public/js/guide.js).
- **[site/worker/search.js](../site/worker/search.js)** is the search. What is inside each place comes from `things.json`, which [pipeline/things.py](../pipeline/things.py) makes from git whenever the lists are sent.
- **[site/worker/mcp/](../site/worker/mcp)** is the MCP server at openheritage.uk/mcp, which AI assistants use. `tools.js` has the tools, and each says what it takes and gives as a JSON Schema, which the tests hold it to. `words.js` has what assistants are told. `views.js` has the pages that a chat can show, whose scripts are `chat.js`, `chat-map.js` and `chat-building.js` in `site/public/js/`. Programs remember the names of tools and what they take, so add to them, and don't rename any. It speaks the protocol itself, because the official library would make the whole Worker nearly three times as big. [server.json](../server.json) is what the [MCP Registry](https://registry.modelcontextprotocol.io) says about it. A maintainer publishes it again, with a new `version`, when it changes.
- **[site/worker/building.js](../site/worker/building.js)** cuts one building out of a place's model, for `/place/<slug>/<thing>.glb`. It reads only as much of the file as it needs.
- **[site/worker/pages.js](../site/worker/pages.js)** makes the front page, the search, the map of every place, and a page for each nation, organisation and place without a model. They come from the published `places.geojson`, `organisations.json` and `things.json`, so a change to any of them shows within about ten minutes of being published.
- **[site/worker/place-file.js](../site/worker/place-file.js)** makes the pages of a place quicker. The lists are megabytes of JSON, so each place also has a small file with all that its own pages need from them: its facts and photographs, the bigger place it belongs to, those nearby and its picture for links. It is `place/<slug>/page.json` on files.openheritage.uk, for places with and without a model. [pipeline/place_files.py](../pipeline/place_files.py) makes them last whenever the lists are sent, with the site's own code, and sends only those that came out different, which `place-files.json` keeps count of. If a file isn't there, the site uses the lists. When a page needs something more from the lists, add it to `placeFile` and add one to `FORMAT`, so that the site doesn't use files from before. They are for our pages, and can change at any time. Other programs should use the place's `.json` address.
- **[site/worker/schema-org.js](../site/worker/schema-org.js)** says what search engines are told about those pages, and what kind of place each one is. Schema.org has few types that suit us, so it goes by a place's tags and names the rest from Wikidata. A new tag for a kind of building may need a line there.
- **`site/public/img/places/`** holds a picture of each place's model for the front page, 800 by 450 pixels, as `<slug>.webp`. The front page shows four places at random, and changes them every five minutes. `python3 -m pipeline cover <slug>` takes it from the map on your computer, and `check` asks for it. Places that are drawn in the model of another, such as Tower Bridge in the Tower of London's, have one too. Lists and the markers on the map show copies 320 pixels wide, which [site/worker/small-pictures.mjs](../site/worker/small-pictures.mjs) makes in `small/` as part of each deploy, so they aren't in git.
- **`site/public/img/country/`** holds the picture of the whole country, which is the map of all places and is under every one of them. `python3 -m pipeline nation` paints it, and nothing else changes it.
- **`site/public/img/sites/`** holds the icons beside links to other websites: OpenCharities and OpenCompanies have their own, and `website.svg` is for a website whose owner has no logo in `logos/`.
- **Pictures for links that are shared** in messages and on social media are made by [pipeline/share.py](../pipeline/share.py) whenever the lists are sent, 1200 by 630 pixels. A place with a model shows its picture from `site/public/img/places/`, a place without one shows its first photograph, and a building or garden in a model shows its own first photograph. Who took a photograph is written on it. They go to `place/<slug>/share.jpg` and `place/<slug>/share/<name>.jpg` on files.openheritage.uk, and `share.json` lists them. A page without one shows its place's, a nation, organisation or tag shows one of its places', and anything else uses `site/public/img/share/openheritage.jpg`.
- **Scripts and styles** are at an address with a version in it, such as `/v/3b9eb4/js/main.js`, which browsers keep for a year. [site/worker/version.mjs](../site/worker/version.mjs) makes the version from what is in the files, so it only changes when one of them does.
- **Old versions of the scripts and styles** are kept in `site/<version>/` on files.openheritage.uk. A deploy takes a few seconds to reach all of Cloudflare, and browsers keep pages for a few minutes, so a page can ask for a version that the Worker answering it doesn't have. The Worker then gets it from there. [site/worker/keep.mjs](../site/worker/keep.mjs) puts each version there before it goes live, as part of the deploy. A version is deleted a week after another replaced it, but the newest three always stay. If they can't be sent, the deploy stops, and the site stays as it was.
- **Safety headers**, such as the one that stops other sites from showing ours in a frame, are in `site/worker/index.js` and again in `site/public/_headers`, for the files that are served as they are. They turn off the camera, the microphone and the visitor's location. If the map ever needs one of those, change it in both.
- **[site/public/llms.txt](../site/public/llms.txt)** tells AI assistants what is here. Change it when an address on [the page about the data](https://openheritage.uk/data) changes. `/.well-known/security.txt` comes from the Worker and lasts a year from the last deploy.
- **files.openheritage.uk** is the `openheritage-builds` bucket itself. The map loads its big files from there, and Cloudflare keeps copies for an hour.

To run it on your computer, use `npm ci` and `npm run dev`. It has an empty bucket of its own, so for a working map use `python3 -m pipeline map` instead. For the front page and the other lists, put the published ones in that bucket first:

```sh
for list in places.geojson organisations.json plants.json contributors.json; do
  curl -s --compressed "https://openheritage.uk/$list" -o "/tmp/$list"
  npx wrangler r2 object put --local "openheritage-builds/$list" --file "/tmp/$list"
done
```

`npm test` tests the Worker.

The "Suggest a fix" links go to the repository named by `REPOSITORY` in [site/public/js/frame.js](../site/public/js/frame.js).

## Who can make something go live

Everything that reaches `main` goes live, so only maintainers can put it there.

- **`main` has two sets of rules**, in Settings, then Rules. One needs a pull request, which only someone who can write here can merge, and lets repository admins past. It asks for no approval, because GitHub doesn't let people approve their own pull requests. If more people are given write access, set its required approvals to 1. The other stops everyone, admins too, from deleting `main` or rewriting its history.
- **A pull request from a fork** is checked without any secret, after a maintainer lets the check run. Nothing it makes is published.
- **Cloudflare** only builds `main`. Turning on its preview builds would run code from other branches with a Cloudflare key, so leave them off.

## Setting it up

The workflow needs a key that can write to the `openheritage-builds` bucket and nothing else.

1. In Cloudflare, open [R2 API tokens](https://dash.cloudflare.com/?to=/:account/r2/api-tokens) and create an account token. Choose "Object Read & Write", and apply it to `openheritage-builds` only.
2. On GitHub, open Settings, then Environments, and make one called `publish`. Limit its deployment branches to `main`.
3. Add two secrets to that environment: `R2_ACCESS_KEY_ID` and `R2_SECRET_ACCESS_KEY`. Don't add them to the repository's own secrets, because code on any branch here can read those.

Pull requests never get the key. They are built by [the check](../.github/workflows/check.yml), which has no secrets. The key can be used by anything merged into `main`, so changes to `.github/`, `pipeline/` and the `requirements` files always need a person to read them first.

To replace the key, make a new one, change the two secrets, then delete the old one in Cloudflare.

The bucket's address needs three things in Cloudflare: the custom domain `files.openheritage.uk`, a CORS policy that lets any site read it, and a cache rule for that domain that makes everything eligible for cache and keeps the time each file asks for.
