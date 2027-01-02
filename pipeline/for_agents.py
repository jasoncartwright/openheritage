"""The photographs for whoever draws a place, which no page shows.

There are tens of thousands, chosen by a program. They are beside the ones that pages show, at
files.openheritage.uk/place/<place>/photo/<id>.webp. photos.csv there lists them all, says whose they are, and which ones the
place's page shows. Git doesn't list them, and pages only show what git lists. Whoever has some sends the pictures straight to those
addresses, signed with a key that site/worker/upload.js knows, and leaves their lines of that table on GitHub in a commit that
no branch has. The workflow "Photographs for agents" adds the lines to the table.

What is in such a commit was never in a pull request. So lines are only taken for pictures that are there, of places that we
have, with a licence that we can use.

Some places also have one photograph from straight above, at files.openheritage.uk/place/<place>/aerial.tif. data/aerial.csv lists
those, so they need no commit: `send_aerial` puts each at its address.
"""

import base64
import csv
import hashlib
import io
import os
import re
import subprocess
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor

from .aside import aside
from .downloads import SITE
from .list_photos import LARGEST, PACKED, send_count
from .list_photos import PHOTOS as SHOWN
from .photos import COLUMNS, FILES, spdx
from .place import AERIAL, ROOT, place_list, rows
from .shapes import Problem

TABLE = "photos.csv"
LISTED = [*COLUMNS, "shown", "rank", "address"]  # `shown` is yes for those on the place's page. The lowest rank is the best
KEY = "~/.config/openheritage-photo.key"  # <its name in upload.js>:<the private half, in base64>
OTHERS = {  # Photographs of other buildings, chosen while data/places.geojson had the place somewhere else. They leave its table
    "goodshaw-chapel": {"commons-113012707", "commons-123118962", "commons-138251258", "commons-165997166"},
    "hadrians-wall-brunton-turret": {"commons-132047847", "commons-132047848", "commons-166574890"},
    "north-hinksey-conduit-house": {"commons-5140426", "commons-158437290"},
}
MESSAGE = "Credits of photographs for agents, to be published [skip ci]"


def pack(folder, table):
    """Make a WebP picture of each line of `table` from <folder>/<id>, whatever kind it is. Returns the files by name."""
    from PIL import Image

    from .landscape.photos import plain

    PACKED.mkdir(parents=True, exist_ok=True)
    theirs, packed = [], {}
    for row in rows(table):
        path = folder / row["id"]
        if not path.exists():
            raise Problem(f"There is no {path}")
        with Image.open(path) as picture:
            picture = plain(picture)
            picture.thumbnail((LARGEST, LARGEST), Image.Resampling.LANCZOS)
            picture.save(PACKED / f"{row['id']}.webp", "WEBP", quality=75, method=4)
        theirs.append(row | dict(zip(("width", "height"), picture.size, strict=True)))
        packed[f"{row['id']}.webp"] = PACKED / f"{row['id']}.webp"
    (PACKED / TABLE).write_text(_text(theirs, ["place", *COLUMNS, "rank"]), encoding="utf-8")
    return packed | {TABLE: PACKED / TABLE}


def send(packed):
    """Put the pictures at their public addresses, then leave their table on GitHub. Returns the commit that has it."""
    sign = _signer()
    given = rows(packed[TABLE])
    with ThreadPoolExecutor(12) as pool:
        list(pool.map(lambda row: _put(f"/{_name(row)}", packed[f"{row['id']}.webp"].read_bytes(), sign), given))
    return aside({TABLE: packed[TABLE]}, MESSAGE)[0]


def send_aerial(folder):
    """Put <folder>/<place>.tif at its public address, for each line of data/aerial.csv. Returns how many."""
    listed = [(f"/place/{row['place']}/aerial.tif", folder / f"{row['place']}.tif", row) for row in rows(AERIAL)]
    for _, path, row in listed:
        if not path.exists():
            raise Problem(f"There is no {path}")
        side = _pixels_across(path)
        if side != round(int(row["across"]) / float(row["resolution"])):
            raise Problem(f"{path} is {side} pixels across, which isn't what data/aerial.csv says")
    sign = _signer()
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(lambda one: _put(one[0], one[1].read_bytes(), sign, "image/tiff"), listed))
    return len(listed)


def _pixels_across(path):
    from PIL import Image

    Image.MAX_IMAGE_PIXELS = None  # they are ours, and the largest is more than it allows
    with Image.open(path) as picture:
        return picture.width


def _signer():
    from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey

    path = os.path.expanduser(KEY)
    if not os.path.exists(path):
        raise Problem(f"Sending photographs needs a key in {KEY}. docs/publishing.md says how to make one")
    with open(path, encoding="ascii") as file:
        name, _, secret = file.read().strip().partition(":")
    key = Ed25519PrivateKey.from_private_bytes(base64.b64decode(secret))

    def sign(path, picture):
        now = int(time.time())
        said = f"{path}\n{now}\n{hashlib.sha256(picture).hexdigest()}"
        return f"Photo {name}:{now}:{base64.b64encode(key.sign(said.encode())).decode()}"

    return sign


def _put(path, picture, sign, kind="image/webp"):
    for wait in (2, 10, 30, None):
        headers = {"Authorization": sign(path, picture), "User-Agent": "openheritage-pipeline", "Content-Type": kind}
        try:
            with urllib.request.urlopen(urllib.request.Request(SITE + path, picture, headers, method="PUT"), timeout=300):
                return
        except urllib.error.HTTPError as error:
            if wait is None or error.code < 500 and error.code != 429:
                raise Problem(f"The site wouldn't take {path}: {error.code} {error.read(200).decode(errors='replace')}") from None
        except OSError as error:
            if wait is None:
                raise Problem(f"{path} couldn't be sent: {error}") from None
        time.sleep(wait)


def publish(bucket, commit, cache, briefly):
    """Add the lines in a commit to the tables at the public address, and count all that are there. Returns how many lines."""
    if not re.fullmatch(r"[0-9a-f]{40}", commit):
        raise Problem("That isn't the whole name of a commit")
    _git("fetch", "--quiet", "--depth=1", "origin", commit)
    given = list(csv.DictReader(io.StringIO(_git("show", f"{commit}:{TABLE}").decode())))
    for row in given:
        _check(row)
    places = list(dict.fromkeys(row["place"] for row in given))
    with ThreadPoolExecutor(16) as pool:
        there = {name for names in pool.map(lambda slug: bucket.names(f"place/{slug}/photo/"), places) for name in names}
    lacking = [_name(row) for row in given if _name(row) not in there]
    if lacking:
        raise Problem(f"{len(lacking)} pictures aren't there, such as {lacking[0]}")
    for slug in places:
        name = f"place/{slug}/photo/{TABLE}"
        before = bucket.picture(name) if name in there else None
        listed = {row["id"]: row for row in csv.DictReader(io.StringIO((before or b"").decode()))}
        listed |= {row["id"]: row for row in given if row["place"] == slug}
        bucket.write(name, _table(slug, listed.values()).encode(), cache)
    send_count(bucket, briefly)
    return len(given)


def _table(slug, listed):
    """All that we have of a place: first those that its page shows, then these, best first."""
    shown = [row | {"shown": "yes", "rank": 0} for row in _shown().get(slug, [])]
    known = {row["id"] for row in shown} | OTHERS.get(slug, set())
    rest = sorted((row for row in listed if row["id"] not in known), key=lambda row: (int(row["rank"]), row["id"]))
    lines = shown + [row | {"shown": ""} for row in rest]
    return _text([row | {"address": f"{FILES}/{_name(row | {'place': slug})}"} for row in lines], LISTED)


def _shown():
    found = {}
    for row in rows(SHOWN):
        found.setdefault(row["place"], []).append(row)
    return found


def _check(row):
    if not re.fullmatch(r"commons-\d+", row["id"]) or row["place"] not in place_list() or not row["rank"].isdigit():
        raise Problem(f"{row['place']} {row['id']} isn't a photograph of a place that we have")
    if row["license"] != spdx(row["license"]) and not row["license"].startswith("LicenseRef-public-domain"):
        raise Problem(f"{row['id']} has a licence that we can't use: {row['license']}")
    if not row["creator"] or not row["source"].startswith("https://commons.wikimedia.org/"):
        raise Problem(f"{row['id']} doesn't say who took it, or where it is from")


def _name(row):
    return f"place/{row['place']}/photo/{row['id']}.webp"


def _text(lines, columns):
    file = io.StringIO()
    table = csv.DictWriter(file, columns, lineterminator="\n", extrasaction="ignore")
    table.writeheader()
    table.writerows(lines)
    return file.getvalue()


def _git(*words):
    done = subprocess.run(["git", *words], capture_output=True, cwd=ROOT, check=False)
    if done.returncode:
        raise Problem(f"`git {words[0]}` stopped: {done.stderr.decode().strip()[-300:]}")
    return done.stdout
