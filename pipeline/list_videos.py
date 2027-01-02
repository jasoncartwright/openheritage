"""The videos on the page of a place, and stills from them for whoever draws it.

data/videos.csv lists them. Like the photographs in list_photos.py, they are too big for git, so whoever has one leaves it on
GitHub in a commit that no branch has, and publishing takes it from there, once. GitHub refuses a file over 100 MB, so a video
is left in pieces and put together again.
"""

import csv
import json
import subprocess
from pathlib import Path

from .aside import aside
from .place import DATA, ROOT, rows
from .shapes import Problem

VIDEOS = DATA / "videos.csv"
NAME = "videos.json"
FILES = "https://files.openheritage.uk"
WIDEST = 1920  # pixels
COVER = 1280  # pixels across, because every visitor gets this one
STILLS = 24  # from each video, spread evenly over it
PIECE = 45_000_000  # bytes. GitHub warns about files over 50 MB
PACKED = ROOT / "build" / "list-videos"
MESSAGE = "Videos to be published [skip ci]"


def listed():
    """What the site needs to know about each video, by place."""
    found = {}
    for row in rows(VIDEOS):
        video = {name: row[name] for name in ("id", "title", "creator", "license")} | {"url": row["source"]}
        video |= {name: int(row[name]) for name in ("year", "width", "height", "seconds") if row[name]}
        found.setdefault(row["place"], []).append(video | {"stills": STILLS})
    return found


def names(video):
    """The video, the picture that shows before it plays, and its stills."""
    return [f"{video}.webm", f"{video}.webp", *(f"{video}-{number:02}.webp" for number in range(1, STILLS + 1))]


def stills(place):
    """The addresses of the stills of a place's videos."""
    videos = [row["id"] for row in rows(VIDEOS) if row["place"] == place]
    return [f"{FILES}/place/{place}/video/{name}" for video in videos for name in names(video)[2:]]


def pack(folder, slugs=()):
    """Take the sound off <folder>/<slug>/<id>.webm for these places, without touching the picture, and make the stills.

    Returns what to leave on GitHub, by name.
    """
    PACKED.mkdir(parents=True, exist_ok=True)
    theirs = [row for row in rows(VIDEOS) if not slugs or row["place"] in slugs]
    if missing := set(slugs) - {row["place"] for row in theirs}:
        raise Problem(f"data/videos.csv has none of {', '.join(sorted(missing))}")
    packed = {}
    for row in theirs:
        path = folder / row["place"] / f"{row['id']}.webm"
        if not path.exists():
            raise Problem(f"There is no {path}")
        width, height, seconds = _measure(path)
        if [str(width), str(height), str(round(seconds))] != [row["width"], row["height"], row["seconds"]]:
            raise Problem(f"{path} is {width} by {height} and lasts {seconds:.0f} seconds, which isn't what data/videos.csv says")
        whole, cover, *several = names(row["id"])
        quiet = ("-map", "0:v:0", "-c", "copy", "-an", "-map_metadata", "-1", "-cues_to_front", "1")
        _run("ffmpeg", "-v", "error", "-y", "-i", path, *quiet, PACKED / whole)
        moments = [float(row["cover"]), *((number + 0.5) * seconds / STILLS for number in range(STILLS))]
        for name, moment in zip((cover, *several), moments, strict=True):
            _still(PACKED / whole, moment, PACKED / name, COVER if name == cover else width)
            packed[name] = PACKED / name
        packed |= _pieces(PACKED / whole)
    return packed


def _measure(path):
    asked = ("-select_streams", "v:0", "-show_entries", "stream=width,height:format=duration", "-of", "json")
    found = json.loads(_run("ffprobe", "-v", "error", *asked, path))
    return found["streams"][0]["width"], found["streams"][0]["height"], float(found["format"]["duration"])


def _still(video, moment, path, across):
    """One picture from a video, no wider than this."""
    from PIL import Image

    loose = path.with_suffix(".png")
    _run("ffmpeg", "-v", "error", "-y", "-ss", f"{moment:.2f}", "-i", video, "-frames:v", "1", loose)
    with Image.open(loose) as picture:
        picture = picture.convert("RGB")
        picture.thumbnail((across, across), Image.Resampling.LANCZOS)
        picture.save(path, "WEBP", quality=80, method=4)
    loose.unlink()


def _pieces(path):
    found = {}
    with open(path, "rb") as file:
        while piece := file.read(PIECE):
            name = f"{path.name}.{len(found):02}"
            (path.parent / name).write_bytes(piece)
            found[name] = path.parent / name
    return found


def send(packed):
    """Leave them on GitHub, and write the commit that has them in the list."""
    commit, _ = aside(packed, MESSAGE)
    lines = rows(VIDEOS)
    with open(VIDEOS, "w", encoding="utf-8", newline="") as file:
        table = csv.DictWriter(file, lines[0], lineterminator="\n")
        table.writeheader()
        table.writerows(row | ({"commit": commit} if f"{row['id']}.webp" in packed else {}) for row in lines)
    return commit


def fetch(video):
    """The files of one video by name, or nothing if GitHub doesn't have them all."""
    commit = next((row["commit"] for row in rows(VIDEOS) if row["id"] == video), "")
    if not commit:
        return {}
    _git("fetch", "--quiet", "--depth=1", "origin", commit)
    whole, *pictures = names(video)
    there = _git("ls-tree", "--name-only", commit).decode().split()
    pieces = sorted(name for name in there if name.startswith(f"{whole}."))
    if not pieces or not set(pictures) <= set(there):
        return {}
    found = {name: _git("show", f"{commit}:{name}") for name in pictures}
    return found | {whole: b"".join(_git("show", f"{commit}:{name}") for name in pieces)}


def _git(*words):
    return subprocess.run(["git", *words], capture_output=True, cwd=ROOT, check=False).stdout


def _run(*words):
    try:
        done = subprocess.run([str(word) for word in words], capture_output=True, text=True, check=False)
    except FileNotFoundError:
        raise Problem(f"This needs {words[0]}, which comes with FFmpeg: https://ffmpeg.org/download.html") from None
    if done.returncode:
        raise Problem(f"{words[0]} stopped on {Path(words[-1]).name}: {done.stderr.strip()[-300:]}")
    return done.stdout
