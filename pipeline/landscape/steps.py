"""Runs the steps of a landscape, leaving out any whose inputs haven't changed.

Each step runs in a process of its own, so that its memory is given back and can be measured. What a step was made from
is kept as a fingerprint in build/work/<place>/steps.json.
"""

import hashlib
import json
import multiprocessing
import sys
import time
from dataclasses import dataclass
from importlib import import_module
from importlib.util import find_spec
from pathlib import Path

from .. import changed
from ..place import PLACES, SHARED
from ..shapes import Problem
from . import BUILD, DOWNLOADS, Job

HERE = Path(__file__).parent
SHARED_CODE = [HERE / "grids.py", HERE / "osm.py", HERE / "mercator.py", HERE.parent / "geo.py"]  # used by most steps
AREA = ("extent", "core", "origin")
DRAWN = ("buildings/*", "buildings.geojson", "barriers.geojson")


@dataclass
class Step:
    """What a step does, and everything that would make it come out differently."""

    what: str
    after: tuple = ()  # earlier steps whose files it reads
    settings: tuple = ()  # fields of place.json
    files: tuple = ()  # in the place's folder
    shared: tuple = ()  # in data/models/shared
    code: tuple = ()  # other modules it uses
    downloads: bool = False  # always run, because it only gets what isn't there yet
    keeps: tuple = ()  # in build/downloads: what it leaves alone once it has it, and later steps read


STEPS = {
    "fetch": Step(
        "download the laser survey, OpenStreetMap, listings and woods",
        settings=("extent", "laser"),
        downloads=True,
        keeps=(
            "{place}/osm.json",
            "{place}/rivers.json",
            "{place}/listed.json",
            "{place}/stands.json",
            "{place}/woods.json",
            "{place}/laser/*/*",
            "{place}/aerial/*",
        ),
    ),
    "satellite": Step(
        "download the satellite pictures for the seasons",
        settings=("extent", "sentinel"),
        downloads=True,
        keeps=("{place}/satellite.npz",),
    ),
    "country": Step(
        "make the picture of the whole country, once for every place", downloads=True, keeps=("country/country.npz",)
    ),
    "laser": Step(
        "turn the laser survey into heights and brightness",
        after=("fetch",),
        settings=("laser", "sea", "felled"),
        code=("faces",),
    ),
    "trees": Step(
        "find every tree and give it a kind",
        after=("fetch", "satellite", "laser"),
        settings=("water", "planting", "no_tree"),
        files=("gardens/*", "woods.geojson", "trees.csv", *DRAWN),
        shared=("plants", "parts", "materials"),
        code=("gardens", "ground", "tracks", "woods", "../scene", "../mesh", "../shapes"),
    ),
    "ground": Step(
        "paint the ground",
        after=("fetch", "satellite", "laser", "trees"),
        settings=("sun", "water", "ground_photo"),
        files=("gardens/*", "barriers.geojson", "rocks.geojson", "ground.webp"),
        shared=("plants",),
        code=("gardens", "tracks", "cliffs"),
    ),
    "tiles": Step(
        "cut the ground into tiles for the map",
        after=("fetch", "satellite", "country", "laser", "ground"),
        settings=("water", "sea", "jumps", "ground_photo", "extend_ways", "infer_pavements"),
        files=("gardens/*", "rocks.geojson", "buildings/*"),
        code=("gardens", "ground", "rocks", "cliffs", "jumps", "roads", "tracks", "../outline"),
    ),
    "rocks": Step(
        "find the height and colour of every stone, and of the cliffs",
        after=("fetch", "laser", "ground"),
        files=("rocks.geojson",),
        code=("northern_ireland", "cliffs"),
    ),
    "features": Step(
        "write the plants, water, paths, walks and listings",
        after=("fetch", "laser", "trees"),
        settings=("walks", "water", "water_reach", "water_colour", "extend_ways", "without_reeds", "sea", "dry"),
        files=("gardens/*", *DRAWN),
        shared=("plants",),
        code=("gardens", "trees", "beyond"),
    ),
    "photos": Step("download and shrink the photographs", downloads=True),
}


def run(slug, wanted=(), photos=True):
    """Bring a landscape up to date, with or without its photographs, or do only the steps asked for, needed or not."""
    if missing := [name for name in ("rasterio", "scipy", "laspy", "PIL") if not find_spec(name)]:
        raise Problem(f"{' and '.join(missing)} can't be found. Run: pip install -r requirements-landscape.txt")
    job = Job(slug)
    notes = Notes(job)
    made = _made(slug, wanted, photos)
    for name in STEPS:
        if (wanted and name not in wanted) or (name == "photos" and not photos):
            continue
        step = STEPS[name]
        if waiting := [earlier for earlier in step.after if earlier not in notes.made]:
            raise Problem(f"{name} needs {' and '.join(waiting)} first. Run them too, or leave out the names to do every step")
        if step.downloads:
            notes.same_downloads(name)
        elif not wanted and notes.up_to_date(name):
            print(f"{name}: nothing has changed", flush=True)
            continue
        print(f"{name}: {step.what}", flush=True)
        notes.forget(name)
        started = time.time()
        memory = _apart(name, slug)
        seconds = time.time() - started
        notes.remember(name, started, seconds, memory)
        print(f"  took {seconds:.0f} s and up to {memory:.1f} GB of memory", flush=True)
    _say_made(slug, made)


def _made(slug, wanted, photos=True):
    """What this run is made from, for publish.py. Doing only some steps of a landscape can't say, but photographs are one step."""
    kinds = ("photo",) if tuple(wanted) == ("photos",) else () if wanted else ("landscape", "photo") if photos else ("landscape",)
    _say_made(slug, {kind: None for kind in kinds or ("landscape",)})  # until it has finished
    return {kind: {"from": changed.WRITTEN[kind](slug), "tools": changed.tools(kind, slug)} for kind in kinds}


def _say_made(slug, made):
    path = BUILD / slug / "made.json"
    before = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps({kind: about for kind, about in {**before, **made}.items() if about}), encoding="utf-8")


def _apart(name, slug):
    """Do a step in a process of its own. Returns the most memory it used, in gigabytes."""
    context = multiprocessing.get_context("spawn")
    ours, theirs = context.Pipe(duplex=False)
    child = context.Process(target=_child, args=(name, slug, theirs))
    child.start()
    theirs.close()
    try:
        problem, memory = ours.recv()
    except EOFError:
        problem, memory = "stopped early. If it says nothing above, the computer probably ran out of memory", 0
    child.join()
    if problem:
        raise Problem(f"{name}: {problem}")
    return memory


def _child(name, slug, answer):
    problem = None
    try:
        import_module(f".{name}", __package__).run(Job(slug))
    except Problem as found:
        problem = str(found)
    answer.send((problem, _memory()))


def _memory():
    try:
        import resource
    except ImportError:  # Windows doesn't say
        return 0
    return resource.getrusage(resource.RUSAGE_SELF).ru_maxrss / (1e9 if sys.platform == "darwin" else 1e6)


class Notes:
    """What each step was last made from, how long it took and which files it wrote."""

    def __init__(self, job):
        self.job, self.path = job, job.work / "steps.json"
        self.made = json.loads(self.path.read_text(encoding="utf-8")) if self.path.exists() else {}

    def fingerprint(self, name):
        step, total = STEPS[name], hashlib.sha256()
        for earlier in step.after:
            total.update(f"{earlier} {self.made[earlier]['print']}\n".encode())
        fields = step.settings if step.downloads else (*AREA, *step.settings)
        total.update(json.dumps({field: self.job.settings.get(field) for field in fields}, sort_keys=True).encode())
        if step.downloads:
            return total.hexdigest()[:16]
        folder = PLACES / self.job.place.slug
        found = [HERE / f"{name}.py", *SHARED_CODE, *(HERE / f"{module}.py" for module in step.code)]
        found += [path for pattern in step.files for path in sorted(folder.glob(pattern))]
        found += [path for kind in step.shared for path in sorted((SHARED / kind).rglob("*")) if path.is_file()]
        for path in found:
            total.update(f"{path.name} {hashlib.sha256(path.read_bytes()).hexdigest()}\n".encode())
        return total.hexdigest()[:16]

    def up_to_date(self, name):
        made = self.made.get(name)
        return bool(made) and made["print"] == self.fingerprint(name) and all((BUILD / file).exists() for file in made["files"])

    def same_downloads(self, name):
        """Files that were downloaded for other settings can't be used, and are too slow to get to throw away unasked."""
        made = self.made.get(name)
        if made and made["settings"] != self.fingerprint(name) and self._kept(name):
            fields = " or ".join(STEPS[name].settings)
            where = ", ".join(STEPS[name].keeps).format(place=self.job.place.slug)
            raise Problem(
                f"{name}: {fields} in place.json has changed since these were downloaded. "
                f"Delete them from build/downloads and run this again: {where}"
            )

    def forget(self, name):
        if self.made.pop(name, None):
            self._save()

    def remember(self, name, started, seconds, memory):
        """A step that downloads goes by the files it has, so replacing one by hand is noticed."""
        settings = self.fingerprint(name)
        if STEPS[name].downloads:
            sizes = [(path.name, path.stat().st_size, path.stat().st_mtime_ns) for path in self._kept(name)]
            stamp, files = hashlib.sha256(json.dumps(sizes).encode()).hexdigest()[:16], []
        else:
            stamp = settings
            files = [
                path.relative_to(BUILD).as_posix()
                for folder in (self.job.work, self.job.out)
                for path in sorted(folder.rglob("*"))
                if path.is_file() and path != self.path and path.stat().st_mtime >= started - 1
            ]
        self.made[name] = {
            "print": stamp,
            "settings": settings,
            "seconds": round(seconds),
            "gigabytes": round(memory, 1),
            "files": files,
        }
        self._save()

    def _kept(self, name):
        patterns = [pattern.format(place=self.job.place.slug) for pattern in STEPS[name].keeps]
        return [path for pattern in patterns for path in sorted(DOWNLOADS.glob(pattern))]

    def _save(self):
        self.path.write_text(json.dumps(self.made, indent=1), encoding="utf-8")
