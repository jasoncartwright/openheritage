"""Says how each place's model came to be: every change to it, when, by whom and what it looked like afterwards.

Git already knows most of this, because a place has a folder of its own and changes arrive as pull requests. So nobody keeps
a list. Each time a place is published, whatever was merged since the last time is added to the `history.json` that is
already public, newest first. There are two kinds of entry:

    change   a pull request, or a commit, that changed the place's own files
    rebuild  only something that places share was changed, such as a material, but this place came out different

What an entry says is written once and then kept, so editing an old pull request on GitHub changes nothing here. To correct
one, or to leave it out, use data/history.json, which has a list for each place.
"""

import io
import json
import os
import re
import shutil
import subprocess
import time
import urllib.error
import urllib.request
from datetime import UTC, datetime

from . import changed
from .downloads import SITE, about, schema_link
from .place import PLACES, ROOT, history_corrections
from .shapes import Problem

REPOSITORY = "OpenCommonsUK/openheritage"
GITHUB = f"https://github.com/{REPOSITORY}"
API = f"https://api.github.com/repos/{REPOSITORY}"
FILES = "https://files.openheritage.uk"
NAME = "history.json"
HEADING = "For its history page"  # in .github/pull_request_template.md
TOOLS = "Built using"  # the heading there with the lines "Agent:", "Model:", "Version:" and "Tokens:"
TOOL = re.compile(r"[ \t]*(?:[-*][ \t]+)?(agent|model|version|tokens)[ \t]*:(.*)", re.IGNORECASE)
NAME_OF_TOOL = re.compile(r"\w[\w .+()'-]{0,59}")  # strangers write these, so nothing that could be an address or a tag
BY_HAND = re.compile(r"by hand\b", re.IGNORECASE)
MOST_MODELS = 5
# What else people call an agent that we know, in small letters. Add one here when somebody writes another.
SAME_AGENT = {
    **dict.fromkeys(("openai codex", "codex cli", "openai codex cli", "chatgpt codex"), "Codex"),
    **dict.fromkeys(("anthropic claude code", "claude code cli", "claude code on the web"), "Claude Code"),
    **dict.fromkeys(("google gemini cli", "gemini-cli"), "Gemini CLI"),
    **dict.fromkeys(("copilot", "copilot cli", "github copilot cli", "github copilot agent"), "GitHub Copilot"),
    **dict.fromkeys(("cursor ai", "cursor agent", "cursor cli"), "Cursor"),
}
# A name made of nothing but these words, such as "An AI agent" or "AI-assisted", doesn't say which one it was.
VAGUE = re.compile(
    r"(?:\W*\b(?:an?|the|some|ai|llm|agents?|agentic|assistants?|assisted|tools?|models?|coding|language|large|generated|with|by|of|help|"
    r"used|unknown|unnamed|undisclosed|anonymous|private|not|no|none|n|known|named|stated|said|disclosed|specified|given)\b)+\W*",
    re.IGNORECASE,
)
NUMBER = re.compile(r"[1-9]\d{0,2}(?:,\d{3}){1,3}|[1-9]\d{0,11}")  # of tokens, such as 1,580,000
# What a pull request says there when nobody could see a difference, such as "Nothing that a visitor can see is different."
NOTHING = re.compile(r"Nothing(?:$|[.,:;]| (?:that )?(?:a )?visitors?\b)", re.IGNORECASE)
MOST_WORDS = 300  # letters in what an entry says
MERGED = re.compile(r"^Merge pull request #(\d+) |\(#(\d+)\)$")
# Only pictures at an address with a commit in it, which is how `screenshots --send` puts them there. What is at such an
# address never changes, so it is what the reviewer saw. One with the name of a branch in it can be different by now.
PICTURE = re.compile(
    r"!\[((?:\\.|[^\]\\])*)\]\((https://raw\.githubusercontent\.com/[\w.-]+/[\w.-]+/[0-9a-f]{40}/([a-z0-9-]+)\.(?:jpg|png|webp))\)"
)
MOST_BYTES = 10_000_000
WIDE = {True: 1200, False: 800}  # pixels, for the first picture of an entry and for the others
REBUILT = "Rebuilt with improvements that every place shares"
GROUND = "Ground and trees made again"


def write(folder, place, before, remade):
    """Write a place's history.json, and any new pictures, into an empty folder.

    `before` is the one that is public now, or None. `remade` is what came out different this time: any of "model" and
    "landscape".
    """
    shutil.rmtree(folder, ignore_errors=True)
    folder.mkdir(parents=True)
    if _git("rev-parse", "--is-shallow-repository") == "true":
        raise Problem("The history of a place needs all of git's. Get the rest with: git fetch --unshallow")
    corrections = history_corrections(place.slug)
    known = {entry["id"]: entry for entry in (before or {}).get("entries", [])}
    now = _git("rev-parse", "HEAD")
    own = [PLACES / slug for slug in (place.slug, *place.facts["properties"].get("old_ids", []))]
    new = []
    for commit in commits("HEAD", own):
        name = f"pull-{commit['pull']}" if commit["pull"] else f"commit-{commit['sha'][:12]}"
        if name not in known and not corrections.get(name, {}).get("hidden"):
            if change := _change(name, commit, place, folder):
                new.append(change)
    entries = new + list(known.values())
    if before and remade and not new:
        entries = _rebuilt(entries, place, own, before["built_from"], remade)
    said = [entry for each in entries if (entry := _corrected(each, corrections))]
    text = json.dumps(whole(place, now, said), ensure_ascii=False, separators=(",", ":"))
    (folder / NAME).write_text(text, encoding="utf-8")


def whole(place, commit, entries):
    """What is published: the entries, with what every one of our files says about itself."""
    top = about(place)
    return {
        **schema_link("history"),
        "url": f"{SITE}/place/{place.slug}/history",
        "json_url": f"{SITE}/place/{place.slug}/{NAME}",
        "place": {key: top[key] for key in ("id", "name", "url", "json_url")},
        **{key: top[key] for key in ("licence", "licence_url", "attribution")},
        "built_from": commit,
        "entries": entries,
    }


def commits(revisions, paths):
    """What was merged into main that changed any of these files, newest first."""
    names = [path.relative_to(ROOT).as_posix() for path in paths]
    lines = _git("log", "--first-parent", "--format=%H%x09%cI%x09%s", revisions, "--", *names).splitlines()
    found = []
    for sha, when, title in (line.split("\t", 2) for line in lines):
        pull = next((int(number) for match in MERGED.finditer(title) for number in match.groups() if number), None)
        if not pull and title.startswith("Merge "):  # a branch that was brought up to date, which says nothing of its own
            continue
        day = datetime.fromisoformat(when).astimezone(UTC).date().isoformat()
        found.append({"sha": sha, "date": day, "title": title, "pull": pull})
    return found


def _change(name, commit, place, folder):
    """The entry for a change to the place's own files, or None if its pull request says that nobody can see it."""
    if commit["pull"]:
        pull = _ask(f"pulls/{commit['pull']}")
        text, title, by, url = pull["body"] or "", pull["title"], pull["user"], f"{GITHUB}/pull/{commit['pull']}"
    else:
        text, title, by = "", commit["title"], _ask(f"commits/{commit['sha']}")["author"]
        url = f"{GITHUB}/commit/{commit['sha']}"
    said = sentence(text)
    if NOTHING.match(said):
        return None
    entry = {"id": name, "kind": "change", "date": commit["date"], "title": said or title}
    if by:
        entry["by"] = by["login"]
    if built := built_using(text):
        entry["built_using"] = built
    entry["url"] = url
    if pictures := _pictures(text, name, folder, place) or _cover(commit, name, folder, place):
        entry["pictures"] = pictures
    return entry


def sentence(text):
    """What a pull request says for the history page, as plain words, or nothing."""
    first = next((part for part in _under(HEADING, text).split("\n\n") if part.strip()), "")
    words = " ".join(re.sub(r"!?\[([^\]]*)\]\([^)]*\)", r"\1", first).replace("**", "").replace("`", "").split())
    return words if len(words) <= MOST_WORDS else words[:MOST_WORDS].rsplit(" ", 1)[0] + "…"


def built_using(text):
    """The agents, the models and the tokens that a pull request says it was made with, or None if it doesn't say.

    Each model belongs to the agent above it, and each version to the model above it. Anything that isn't a plain name, or a
    plain number of tokens, is left out.
    """
    parts, tokens = [{"models": []}], None
    lines = _under(TOOLS, text).replace("**", "").replace("`", "").splitlines()
    for kind, value in (found.groups() for line in lines if (found := TOOL.fullmatch(line))):
        kind, value = kind.lower(), " ".join(value.split())
        plain, models = NAME_OF_TOOL.fullmatch(value), parts[-1]["models"]
        if kind == "agent":  # also one without a plain name, so that its models don't go to the agent before it
            parts.append({"agent": value if plain else None, "models": []})
        elif kind == "model":  # and the same for a model and its version
            models.append({"model": value} if plain else {})
        elif kind == "tokens":
            tokens = tokens or (int(value.replace(",", "")) if NUMBER.fullmatch(value) else None)
        elif plain and models:
            models[-1].setdefault("version", value)
    for part in parts:
        part["models"] = [each for each in part["models"] if "model" in each]
    if built := tidied({"tokens": tokens, "also": parts}):
        return built
    return {"by_hand": True} if any(BY_HAND.match(line.strip()) for line in lines) else None


def parts(built):
    """Each agent of a change with its own models, the one that did most first. Nearly every change has only one."""
    main = {key: built[key] for key in ("agent", "models") if key in built}
    return [*([main] if main else []), *built.get("also", [])]


def tidied(built):
    """What something was built using, with one name for each agent and without names that don't say which it was.

    Nothing is left if neither an agent nor a model is named, because tokens say nothing by themselves.
    """
    if "by_hand" in built:
        return built
    by_agent, room = {}, MOST_MODELS
    for part in parts(built):
        agent = part.get("agent") or ""
        agent = "" if VAGUE.fullmatch(agent) else SAME_AGENT.get(agent.casefold(), agent)
        models = [each for each in part.get("models", []) if not VAGUE.fullmatch(each["model"])][:room]
        room -= len(models)
        if agent or models:
            by_agent.setdefault(agent.casefold(), {"agent": agent, "models": []})["models"] += models
    if not by_agent:
        return None
    main, *also = [{key: value for key, value in part.items() if value} for part in by_agent.values()][:MOST_MODELS]
    return main | {key: value for key, value in (("tokens", built.get("tokens")), ("also", also)) if value}


def _under(heading, text):
    """What is under a heading of a pull request, without the comments of the template."""
    text = re.sub(r"<!--.*?-->", "", text.replace("\r\n", "\n"), flags=re.DOTALL)
    found = re.search(rf"^## {heading}[ \t]*\n(.*?)(?=^#|\Z)", text, flags=re.DOTALL | re.MULTILINE)
    return found[1] if found else ""


def _rebuilt(entries, place, own, since, remade):
    """Add that a place came out different though nobody changed its files, and which pull requests did it.

    Files can differ when what they show doesn't. So a pull request that says nobody can see a difference isn't named, and
    if all of them do, nothing is added.
    """
    shared = [*changed.shared(place.slug), *changed.code("build.py")]
    if "landscape" in remade:
        shared += changed.landscape_code()
    because, unseen = [], bool(commits(f"{since}..HEAD", own))  # its own that are left out, as there would be an entry
    for commit in commits(f"{since}..HEAD", shared):
        if commit["pull"]:
            pull = _ask(f"pulls/{commit['pull']}")
            said = sentence(pull["body"] or "")
            if NOTHING.match(said):
                unseen = True
            else:
                because.append({"title": said or pull["title"], "url": f"{GITHUB}/pull/{commit['pull']}"})
    if unseen and not because and "landscape" not in remade:
        return entries
    today = datetime.now(UTC).date().isoformat()
    last = entries[0] if entries else {}
    if last.get("kind") == "rebuild" and last["date"] == today:  # several in one day are one entry
        because += [each for each in last.get("because", []) if each not in because]
        entries = entries[1:]
    title = REBUILT if because or "model" in remade else GROUND
    entry = {"id": f"rebuild-{today}", "kind": "rebuild", "date": today, "title": title}
    return [entry | ({"because": because} if because else {}), *entries]


def _corrected(entry, corrections):
    said = corrections.get(entry["id"], {})
    if said.get("hidden"):
        return None
    entry = entry | said
    built = tidied(entry.pop("built_using", {}))  # also of entries from before a name was known to be another's
    return entry | ({"built_using": built} if built else {})


# Pictures


def _pictures(text, name, folder, place):
    """Keep a copy of each screenshot in a pull request, because GitHub doesn't promise to keep them."""
    kept, seen = [], set()
    for title, address, of in PICTURE.findall(text):
        if of in seen:
            continue
        seen.add(of)
        try:
            kept.append(_keep(_get(address), f"{name}-{of}", re.sub(r"\\(.)", r"\1", title), not kept, folder, place))
        except (OSError, ValueError) as error:  # a picture that has gone shouldn't stop the place from being published
            print(f"{place.slug}: {address} isn't in its history. {error!r}", flush=True)
    return kept


def _cover(commit, name, folder, place):
    """Without screenshots, the picture for the front page as it was then, if the same change made a new one."""
    paths = [f"{top}/img/places/{place.slug}.webp" for top in ("site/public", "site")]  # in site/ until December 2026
    path = _git("diff", "--name-only", "--diff-filter=AM", f"{commit['sha']}^", commit["sha"], "--", *paths).strip()
    if not path:
        return []
    picture = subprocess.run(["git", "show", f"{commit['sha']}:{path}"], cwd=ROOT, capture_output=True, check=True).stdout
    return [_keep(picture, f"{name}-cover", place.facts["properties"]["name"], True, folder, place)]


def _keep(picture, name, title, first, folder, place):
    from PIL import Image

    with Image.open(io.BytesIO(picture), formats=("JPEG", "PNG", "WEBP")) as image:
        small = image.convert("RGB")
        small.thumbnail((WIDE[first], WIDE[first]), Image.Resampling.LANCZOS)
        small.save(folder / f"{name}.webp", quality=82, method=6)
    address = f"{FILES}/place/{place.slug}/history/{name}.webp"
    return {"title": title, "url": address, "width": small.width, "height": small.height}


# Asking


def _ask(path):
    """Something about the repository, from GitHub. It is public, but without a token it answers only 60 times an hour."""
    token = os.environ.get("GITHUB_TOKEN")
    try:
        return json.loads(_get(f"{API}/{path}", {"Authorization": f"Bearer {token}"} if token else {}))
    except urllib.error.URLError as error:
        raise Problem(f"GitHub didn't say what is in {path}, which the place's history needs: {error}") from error


def _get(address, headers=None):
    request = urllib.request.Request(address, headers={"User-Agent": "openheritage-publish/1.0", **(headers or {})})
    for wait in (2, 10, None):
        try:
            with urllib.request.urlopen(request, timeout=60) as answer:
                body = answer.read(MOST_BYTES + 1)
            if len(body) > MOST_BYTES:
                raise ValueError(f"{address} is more than {MOST_BYTES // 1_000_000} MB")
            return body
        except urllib.error.URLError as error:
            if wait is None or (isinstance(error, urllib.error.HTTPError) and error.code in (401, 404, 410, 422)):
                raise
            time.sleep(wait)


def _git(*words):
    done = subprocess.run(["git", *words], cwd=ROOT, capture_output=True, text=True, check=False)
    if done.returncode:
        raise Problem(f"`git {words[0]}` stopped: {done.stderr.strip()[-300:]}")
    return done.stdout.strip()
