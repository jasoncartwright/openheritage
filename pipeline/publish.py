"""Builds the places that changed and puts them on Cloudflare R2, where the map reads them.

Every file keeps one address, and only files that have changed are sent. Copies are kept for up to an hour, so after a change
some of a place's files could be old and some new. To stop them being mixed, `latest.json` holds a version for each kind of
file, and the map adds it to the addresses it asks for, as in `photo/thumbs.json?v=3b9eb4`. R2 takes no notice of
that, but a new version is never answered with an old copy. `latest.json` is written last.

    place/<slug>/latest.json      which folder each kind is in, its version, and what it was made from
    place/<slug>/model/           what `build` makes
    place/<slug>/landscape/       the ground, trees and water
    place/<slug>/photo/           the photographs. Some places have more than they show. for_agents.py sends those and their list
    place/<slug>/history/         every change to the place, with pictures. history.py makes it
    places.geojson                the list of every place
    organisations.json            who looks after them
    plants.json                   the kinds of plant, with their ids in other lists
    contributors.json             who has added places or changed the site. contributors.py makes it
    contributor/<name>.webp       their pictures
    photos.json                   the photographs of places with no model yet, which are in place/<slug>/photo/ like the others
    photo-count.json              how many photographs there are at all, with those for agents
    videos.json                   the videos of places, which are in place/<slug>/video/ with stills from them
    things.json                   every building, garden and walk with an address of its own, for the search. things.py makes it
    share.json                    the pictures for links that are shared, which are place/<slug>/share.jpg and
                                  place/<slug>/share/<thing>.jpg. share.py makes them
    place/<slug>/page.json        what the lists say about one place, for its page. place_files.py makes them
    place-files.json              the version of each of those
    renamed.json                  the ids that places used to have, and what they are now
    schema/<name>.json            what each published file can hold, which it links to
    schema/repository/<name>.json what the files in git can hold, which the others use

What each kind was `made` from is a fingerprint from changed.py. It is written with the version, in one go, so a place is out
of date until the moment that all of it has been sent. Whatever goes wrong before that, the next run does it again.
"""

import gzip
import hashlib
import json
import os
import subprocess
import tempfile
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from functools import partial
from pathlib import Path

from . import changed, contributors, history, list_photos, list_videos, place_files, share, things
from .build import BUILD, build
from .check import check
from .downloads import SITE, every_organisation, every_place, every_plant, renamed, write_plants, write_walks
from .place import PLACES, ROOT, Place, place_list, places
from .schema import SCHEMAS
from .shapes import Problem
from .side_by_side import side_by_side

ENDPOINT = "https://211195b9bf606f797a6d2dbc0bf41791.r2.cloudflarestorage.com"
BUCKET = "openheritage-builds"
FILES = "https://files.openheritage.uk"
NEW = "new"

HOUR = "public, max-age=3600"
BRIEFLY = "public, max-age=60"
KINDS = {
    ".csv": "text/csv; charset=utf-8",
    ".json": "application/json",
    ".geojson": "application/geo+json",
    ".glb": "model/gltf-binary",
    ".bin": "application/octet-stream",
    ".webp": "image/webp",
    ".jpg": "image/jpeg",
    ".png": "image/png",
    ".webm": "video/webm",
    ".pbf": "application/vnd.openstreetmap.data+protobuf",
    ".tif": "image/tiff",
    ".laz": "application/octet-stream",
    ".vrt": "application/xml",
}
SQUEEZED = (".glb", ".bin", ".geojson")  # Cloudflare squeezes JSON as it goes out, but not models, and plants are 40 MB before
# Made by pipeline/landscape, because they need the laser survey. Beside each is its folder in build/<slug>/.
SLOW = {"landscape": "landscape", "photo": "photos"}
HISTORY = "history"  # a kind of its own, because it has pictures that are only here
MADE = "made.json"  # in build/<slug>/: what the last landscape and photographs were made from
MOST_PLACES = 250  # landscapes in one run. GitHub allows 256
PATIENCE = 240  # seconds for a new version to reach the public addresses. Copies of latest.json are kept for 60
AGENT = {"User-Agent": "openheritage-publish/1.0"}  # Cloudflare turns away Python's own name


class Bucket:
    """The few things we ask of R2."""

    def __init__(self):
        import boto3
        from botocore.config import Config

        key, secret = os.environ.get("R2_ACCESS_KEY_ID"), os.environ.get("R2_SECRET_ACCESS_KEY")
        if not key or not secret:
            raise Problem(
                "Publishing needs R2_ACCESS_KEY_ID and R2_SECRET_ACCESS_KEY. docs/publishing.md says where they come from"
            )
        settings = Config(retries={"mode": "standard", "max_attempts": 5}, request_checksum_calculation="when_required")
        self.client = boto3.client(
            "s3", endpoint_url=ENDPOINT, aws_access_key_id=key, aws_secret_access_key=secret, region_name="auto", config=settings
        )

    def names(self, start):
        """Every name that begins this way, with its tag, which R2 makes from what is in the file."""
        pages = self.client.get_paginator("list_objects_v2").paginate(Bucket=BUCKET, Prefix=start)
        return {item["Key"]: item["ETag"].strip('"') for page in pages for item in page.get("Contents", [])}

    def read(self, name):
        """A JSON file and its tag, or two Nones if it isn't there."""
        try:
            answer = self.client.get_object(Bucket=BUCKET, Key=name)
        except self.client.exceptions.NoSuchKey:
            return None, None
        return json.load(answer["Body"]), answer["ETag"]

    def picture(self, name):
        """What is in a file as it is stored, or None if it isn't there."""
        try:
            return self.client.get_object(Bucket=BUCKET, Key=name)["Body"].read()
        except self.client.exceptions.NoSuchKey:
            return None

    def write(self, name, body, cache, tag=None):
        """`tag` refuses to write over a file that has changed since it was read, or over any file if it is NEW."""
        kind = KINDS[os.path.splitext(name)[1]]
        body = squeezed(name, body)
        extra = {} if tag is None else {"IfNoneMatch": "*"} if tag == NEW else {"IfMatch": tag}
        if name.endswith(SQUEEZED):
            extra["ContentEncoding"] = "gzip"
        self.client.put_object(Bucket=BUCKET, Key=name, Body=body, ContentType=kind, CacheControl=cache, **extra)


    def delete(self, name):
        self.client.delete_object(Bucket=BUCKET, Key=name)


def squeezed(name, body):
    """A file as it is stored. The same contents always come out the same."""
    return gzip.compress(body, mtime=0) if name.endswith(SQUEEZED) else body


class Public:
    """What is published, read from the public addresses, which needs no key."""

    def read(self, name):
        try:  # an address that nobody has asked for before is never answered with a copy
            return json.loads(_get(f"{FILES}/{name}?at={time.time_ns()}")), None
        except urllib.error.HTTPError as error:
            if error.code == 404:
                return None, None
            raise


# What is out of date


def waiting(source, slugs=None):
    """What has to be made again, going by what each place on the public map was made from. Any of these can be empty:

    landscapes  the kinds of slow file that each place needs, by place
    models      places that only need their models and data files
    old         places whose landscape or photographs were made by code that has changed since
    """
    slugs = places() if slugs is None else slugs
    latest = _latest(source, slugs)
    landscapes, models, old = {}, [], []
    for slug, about in latest.items():
        made = about.get("made", {})
        if kinds := [kind for kind, written in changed.WRITTEN.items() if made.get(kind, {}).get("from") != written(slug)]:
            landscapes[slug] = kinds
        elif (model := made.get("model", {})).get("from") != changed.model(slug, model.get("plants", ())):
            models.append(slug)
        if any(kind in made and made[kind]["tools"] != changed.tools(kind, slug) for kind in SLOW):
            old.append(slug)
    return {"landscapes": landscapes, "models": models, "old": old}


def same_models(slug):
    """Whether the models on the public map were made from just what is here, so that building them would change nothing."""
    made = (Public().read(f"place/{slug}/latest.json")[0] or {}).get("made", {}).get("model", {})
    return made.get("from") == changed.model(slug, made.get("plants", ()))


def _latest(source, slugs):
    with ThreadPoolExecutor(16) as pool:
        return dict(zip(slugs, pool.map(lambda slug: source.read(f"place/{slug}/latest.json")[0] or {}, slugs)))


# Sending


def publish(bucket, slugs):
    """Check, build and send the models and data files of these places. One that fails doesn't stop the others.

    One that main has newer files of is left out. They may be on their way already, and the two must not be mixed.
    """
    return _each(bucket, slugs, lambda slug: None if overtaken(slug) else _models(bucket, slug, {}, {}))


def publish_slow(bucket, slug):
    """Send the landscape and photographs that are in build/ together with the models, so that they appear at the same time.

    Returns what is now current, or None if something newer is on its way.
    """
    path = BUILD / slug / MADE
    made = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
    kinds = [kind for kind, folder in SLOW.items() if any((BUILD / slug / folder).glob("*"))]
    if not kinds:
        raise Problem(f"build/{slug}/ has no landscape or photographs, so there is nothing to send")
    if behind := [kind for kind in kinds if kind in made and made[kind]["from"] != changed.WRITTEN[kind](slug)]:
        print(f"{slug}: its files have changed since its {' and '.join(behind)} was made. The run for that change sends it")
        return None

    def send_it(slug):
        found = {kind: files(BUILD / slug / SLOW[kind]) for kind in kinds}
        if "landscape" in kinds:
            place = Place(PLACES / slug)
            write_plants(BUILD / slug / "landscape", place)
            write_walks(BUILD / slug / "landscape", place)
            found["landscape"] = files(BUILD / slug / "landscape")
        return _models(bucket, slug, found, made)

    return _each(bucket, [slug], send_it, newest=False)[slug]


def _models(bucket, slug, found, made):
    """Send a place's models, which `_ready` has built, with whatever else was found."""
    plants = _plants(bucket, slug, found)
    made = {**{kind: made.get(kind) for kind in found}, "model": {"from": changed.model(slug, plants), "plants": plants}}
    found = {**found, "model": models(slug)}
    folder = BUILD / slug / HISTORY
    before, _ = bucket.read(f"place/{slug}/{HISTORY}/{history.NAME}")
    history.write(folder, Place(PLACES / slug), before, _remade(bucket, slug, found) if before else [])
    if "landscape" not in found:
        _send_walks(bucket, slug)
    return send(bucket, slug, {**found, HISTORY: files(folder)}, made)


def _send_walks(bucket, slug):
    """Send again what we say about each walk. Its line is from the landscape that is there, which may be older than the rest."""
    there = f"place/{slug}/landscape/"
    if not (routes := bucket.read(f"{there}walks.json")[0]):
        return
    with tempfile.TemporaryDirectory() as folder:
        (Path(folder) / "walks.json").write_bytes(_json(routes))
        for path in write_walks(Path(folder), Place(PLACES / slug)):
            bucket.write(f"{there}walk/{path.name}", path.read_bytes(), HOUR)


def _plants(bucket, slug, found):
    """The kinds of plant in its landscape: the one that is sent now, or else the one that is already there."""
    if "landscape" in found:
        packed = json.loads((BUILD / slug / "landscape" / "plants.json").read_text(encoding="utf-8"))
    else:
        packed = bucket.read(f"place/{slug}/landscape/plants.json")[0]
    return packed["kinds"] if packed else []


def _remade(bucket, slug, found):
    """Which of its models and landscape a visitor will see a difference in. Data files don't count."""
    seen = {
        "model": lambda name: name.endswith(".glb"),
        "landscape": lambda name: not name.startswith("walk/") and name != "plants.geojson",
    }
    remade = []
    for kind in seen.keys() & found.keys():
        there = bucket.names(f"place/{slug}/{kind}/")
        tags = _tags({name: path for name, path in found[kind].items() if seen[kind](name)})
        if any(there.get(f"place/{slug}/{kind}/{name}") != tag for name, tag in tags.items()):
            remade.append(kind)
    return remade


def overtaken(slug):
    """Whether somebody merged a change to a place's files after the commit that is here. The run for that change sends it."""
    folder = (PLACES / slug).relative_to(ROOT).as_posix()
    try:
        git = partial(subprocess.run, cwd=ROOT, check=True, capture_output=True, text=True, timeout=60)
        git(["git", "fetch", "--quiet", "origin", "main"])
        newer = git(["git", "log", "-1", "--format=%h", "HEAD..FETCH_HEAD", "--", folder]).stdout.strip()
    except (OSError, subprocess.SubprocessError):  # without GitHub there is nothing to go by, and this is the newest we have
        return False
    if newer:
        print(f"{slug}: its files have changed since, in {newer}. The run for that change sends it", flush=True)
    return bool(newer)


def left_to(names):
    """The address of another run of Publish with one of these jobs still waiting to send, or None.

    Jobs that send take turns, and each does all that is out of date when its turn comes, so only the last has to. If GitHub
    doesn't say, there is nobody to leave it to.
    """
    if not (ours := os.environ.get("GITHUB_RUN_ID")):
        return None
    try:
        for run in history._ask("actions/workflows/publish.yml/runs?branch=main&per_page=100")["workflow_runs"]:
            if run["status"] == "completed" or str(run["id"]) == ours:
                continue
            for job in history._ask(f"actions/runs/{run['id']}/jobs?per_page=100")["jobs"]:
                if job["name"] in names and job["status"] in ("queued", "pending", "waiting"):
                    return run["html_url"]
    except (Problem, OSError, ValueError, KeyError) as error:
        print(f"Can't tell whether another run is waiting to send. {error!r}", flush=True)
    return None


def _each(bucket, slugs, do, newest=True):
    """Check and build each place, then do something with it. Returns what is current for each, or says which went wrong.

    `newest` is False when something newer could be sending at the same time, so its schemas aren't written over.
    """
    if wrong := check([]).problems:
        raise Problem("Nothing was published. " + "; ".join(wrong))
    send_schemas(bucket, newest)
    current, failed = {}, {}
    for slug, wrong in side_by_side(_ready, slugs):
        try:
            if wrong:
                raise Problem(wrong)
            current[slug] = do(slug)
        except Exception as error:  # whatever it is, the other places still have to be sent
            failed[slug] = f"{slug} wasn't published. {error if isinstance(error, Problem) else repr(error)}"
            print(failed[slug], flush=True)
    failed |= served({slug: latest for slug, latest in current.items() if latest})
    if failed:
        raise Problem("\n".join(failed.values()))
    return current


def _ready(slug):
    """Check a place and build its models. Returns what is wrong, or None."""
    try:
        if wrong := check([slug], shared=False).problems:
            return "; ".join(wrong)
        build(slug)
    except Exception as error:  # whatever it is, the other places still have to be sent
        return str(error) if isinstance(error, Problem) else repr(error)


def send_schemas(bucket, newest=True):
    """Send the schemas first, so that nothing links to one that isn't there. Each goes to the address in its `$id`.

    Unless these are the newest, only those that aren't there at all are sent.
    """
    there = {} if newest else bucket.names("schema/")
    for path in sorted(SCHEMAS.glob("*.schema.json")):
        body = path.read_bytes()
        name = json.loads(body)["$id"].removeprefix(f"{SITE}/")
        if name not in there:
            bucket.write(name, body, HOUR)


def send_list(bucket):
    """Send the lists of places and organisations, with links to the places that have everything the map needs."""
    began = [("", time.monotonic())]
    done = lambda what: began.append((what, time.monotonic()))
    latest = _latest(bucket, places())
    shown = {slug for slug, kinds in latest.items() if {"model", *SLOW} <= set(kinds)}
    place_files.forget(bucket, place_list())
    lists = {"places.geojson": every_place(shown), "organisations.json": every_organisation()}
    for name, body in lists.items():
        bucket.write(name, body, BRIEFLY)
    bucket.write("plants.json", every_plant(), BRIEFLY)
    bucket.write("renamed.json", renamed(), BRIEFLY)
    bucket.write(things.NAME, things.packed({slug: _things(bucket, slug) for slug in sorted(shown)}), BRIEFLY)
    done("places")
    photos = _send_photos(bucket)
    done("photographs")
    list_photos.send_count(bucket, BRIEFLY)
    done("counting photographs")
    videos = _send_videos(bucket)
    done("videos")
    _send_contributors(bucket)
    done("contributors")
    # After the rest, because the first time takes minutes
    if pictures := share.send(bucket, shown, photos, lambda name, body: bucket.write(name, body, HOUR)):
        bucket.write(share.NAME, _json(pictures), BRIEFLY)
    done("pictures for links")
    pictures = pictures or bucket.read(share.NAME)[0] or {}
    # Last, because these are made from what was sent just now
    lists |= {list_photos.NAME: _json(photos), list_videos.NAME: _json(videos), share.NAME: _json(pictures)}
    print(f"{place_files.send(bucket, lists, BRIEFLY)} files for the pages of places sent", flush=True)
    done("pages of places")
    took = [f"{what} {now - before:.0f} s" for (_, before), (what, now) in zip(began, began[1:])]
    print(f"The lists took {began[-1][1] - began[0][1]:.0f} s: {', '.join(took)}", flush=True)


def _things(bucket, slug):
    """What is in a place, without anything that hasn't been sent yet."""
    published = {}
    for start, kind in ((f"place/{slug}/model/thing/", ""), (f"place/{slug}/landscape/walk/", "walk/")):
        published |= {kind + name.removeprefix(start).removesuffix(".json"): name for name in bucket.names(start)}
    return things.things(Place(PLACES / slug), published)


def _send_photos(bucket):
    """Send the photographs of places with no model yet that aren't there, and then the list of all that are, which it returns."""
    before = bucket.read(list_photos.NAME)[0] or {}
    there = {(slug, photo["id"]) for slug, photos in before.items() for photo in photos}
    given = list_photos.listed()
    new = [(slug, photo["id"]) for slug, photos in given.items() for photo in photos if (slug, photo["id"]) not in there]
    pictures = list_photos.fetch({photo for _, photo in new}) if new else {}
    ready = [(slug, photo) for slug, photo in new if pictures.keys() >= set(list_photos.names(photo))]
    sending = [(f"place/{slug}/photo/{name}", pictures[name]) for slug, photo in ready for name in list_photos.names(photo)]
    with ThreadPoolExecutor(16) as pool:
        list(pool.map(lambda each: bucket.write(*each, HOUR), sending))
    if len(ready) < len(new):
        print(f"{len(new) - len(ready)} photographs in data/photos.csv aren't on GitHub, so they weren't sent", flush=True)
    there |= set(ready)
    shown = {slug: [photo for photo in photos if (slug, photo["id"]) in there] for slug, photos in given.items()}
    listed = {slug: photos for slug, photos in shown.items() if photos}
    if listed != before:
        bucket.write(list_photos.NAME, _json(listed), BRIEFLY)
    return listed


def _send_videos(bucket):
    """The same for videos, one at a time, because each can be 150 MB."""
    before = bucket.read(list_videos.NAME)[0] or {}
    there = {(slug, video["id"]) for slug, videos in before.items() for video in videos}
    listed = {}
    for slug, videos in list_videos.listed().items():
        for video in videos:
            if (slug, video["id"]) not in there:
                files = list_videos.fetch(video["id"])
                if not files:
                    print(f"{video['id']} in data/videos.csv isn't on GitHub, so it wasn't sent", flush=True)
                    continue
                for name, body in files.items():
                    bucket.write(f"place/{slug}/video/{name}", body, HOUR)
            listed.setdefault(slug, []).append(video)
    if listed != before:
        bucket.write(list_videos.NAME, _json(listed), BRIEFLY)
    return listed


def _send_contributors(bucket):
    """Send the list of contributors. If GitHub doesn't answer, the one that is there stays until the next run."""
    try:
        listed, pictures = contributors.contributors()
    except Problem as problem:
        print(f"The list of contributors wasn't sent. {problem}", flush=True)
        return
    for name, picture in pictures.items():
        bucket.write(name, picture, HOUR)
    bucket.write(contributors.NAME, listed, BRIEFLY)


def models(slug):
    """What `build` made, without the slow files and what is only for this computer."""
    ours = (*SLOW.values(), HISTORY, "latest.json", MADE)
    return {name: path for name, path in files(BUILD / slug).items() if name.split("/")[0] not in ours}


def files(folder):
    return {path.relative_to(folder).as_posix(): path for path in sorted(folder.rglob("*")) if path.is_file()}


def _tags(theirs):
    """The tag that R2 gives each file, once it has it."""
    return {name: hashlib.md5(squeezed(name, path.read_bytes())).hexdigest() for name, path in theirs.items()}


def send(bucket, slug, found, made):
    """Send the files of each kind that are new or different, then tell the map, once, that there are new versions."""
    place = f"place/{slug}"
    versions = {}
    for kind, theirs in found.items():
        if not theirs:
            raise Problem(f"There are no {kind} files to send")
        there = bucket.names(f"{place}/{kind}/")
        tags = _tags(theirs)
        wanted = [name for name, tag in tags.items() if there.get(f"{place}/{kind}/{name}") != tag]
        with ThreadPoolExecutor(16) as pool:
            list(pool.map(lambda name: bucket.write(f"{place}/{kind}/{name}", theirs[name].read_bytes(), HOUR), wanted))
        versions[kind] = version(tags)
        print(f"{slug}: {kind} {versions[kind]}, {len(wanted)} of {len(theirs)} files sent", flush=True)
    before, tag = bucket.read(f"{place}/latest.json")
    before = before or {}
    latest = {**before, **{kind: kind for kind in found}, "versions": {**before.get("versions", {}), **versions}}
    # A kind that doesn't say what it was made from is out of date, so it is made again by the next run
    latest["made"] = {kind: about for kind, about in {**before.get("made", {}), **made}.items() if about}
    if latest != before:
        bucket.write(f"{place}/latest.json", _json(latest), BRIEFLY, tag or NEW)
    return latest


# Looking at what visitors get


def served(current):
    """See that the public map really has these versions. Returns what is wrong, by place."""
    end = time.monotonic() + PATIENCE
    with ThreadPoolExecutor(8) as pool:
        found = pool.map(lambda each: _arrives(*each, end), current.items())
        return {slug: wrong for slug, wrong in zip(current, found) if wrong}


def _arrives(slug, latest, end):
    """Ask for a place until it is the version that was sent. Copies of the old one can be kept for a minute."""
    while wrong := _wrong(slug, latest):
        if time.monotonic() > end:
            return f"{slug} was sent, but visitors don't get it: {wrong}"
        time.sleep(10)


def _wrong(slug, latest):
    """What is wrong with what a visitor gets now, or None."""
    try:
        if json.loads(_get(f"{FILES}/place/{slug}/latest.json")).get("versions") != latest["versions"]:
            return "latest.json is an older one"
        for kind, name in {"model": "page.json", "landscape": "features.json", "photo": "thumbs.json"}.items():
            if kind in latest:
                json.loads(_get(f"{FILES}/place/{slug}/{kind}/{name}?v={latest['versions'][kind]}"))
        if {"model", *SLOW} <= set(latest):  # until then it has no page with a map
            page = _get(f"{SITE}/place/{slug}").decode()
            if missing := [kind for kind, name in latest["versions"].items() if name not in page]:
                return f"its page has an older {' and '.join(missing)}"
    except (OSError, ValueError) as error:
        return repr(error)


def _get(address):
    with urllib.request.urlopen(urllib.request.Request(address, headers=AGENT), timeout=60) as answer:
        return answer.read()


def version(tags):
    """A short name that is different whenever anything in the folder is."""
    return hashlib.sha256("".join(f"{name}\0{tag}\n" for name, tag in tags.items()).encode()).hexdigest()[:6]


def _json(value):
    return json.dumps(value, separators=(",", ":")).encode()
