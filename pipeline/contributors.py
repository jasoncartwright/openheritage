"""Says who has added places to the site or changed it, for openheritage.uk/contributors.

It is worked out from the start each time the lists are sent, so nobody keeps it. GitHub knows who sent each pull request, and
git knows which of them added a place. A change is a pull request that was merged into main, whatever is in it, and it counts
for whoever sent it, also if an agent did the work. What each was made with, for the same page and for /contributors/agents, is what
history.py reads for the history of a place: "Built using" in the pull request, or data/history.json. Only what GitHub shows everyone is used: a name there and its picture.
"""

import io
import json
from collections import Counter

from . import history
from .downloads import LICENCE, SITE, attribution, renamed, schema_link
from .place import HISTORY, PLACES, ROOT, place_list, places, read
from .shapes import Problem

NAME = "contributors.json"
FILES = "https://files.openheritage.uk"
PAGE = 100  # pull requests in one answer, which is the most that GitHub gives
SIZE = 96  # pixels, twice what the page shows
NO_TOTAL = {"up_to": 0}
AGENTS = {"claude"}  # GitHub says that these are people. It knows its other bots


def contributors():
    """The list as it is published, and the pictures that go with it, by name."""
    merged = {pull["number"]: pull for pull in _merged()}
    places_of = {}
    for slug, number in _added().items():
        places_of.setdefault(number, []).append(slug)
    said, totals = _said(), read(HISTORY).get("people", {})
    people, pictures, used = {}, {}, []
    for number, pull in sorted(merged.items(), key=lambda each: each[1]["merged_at"], reverse=True):
        who = pull["user"]
        if not who or who["type"] != "User" or who["login"].lower() in AGENTS:
            continue
        if who["login"] not in people:
            latest = pull["merged_at"][:10]
            about = {"name": who["login"], "url": who["html_url"], "places_added": [], "changes": 0, "latest": latest}
            people[who["login"]] = about
            if picture := _picture(who["avatar_url"]):
                name = f"contributor/{who['login'].lower()}.webp"
                pictures[name] = picture
                about["picture"] = f"{FILES}/{name}"
        person = people[who["login"]]
        person["changes"] += 1
        added = [_place(slug) for slug in places_of.get(number, [])]
        person["places_added"] += added
        built = history.tidied(said.get(number, {})) or history.built_using(pull.get("body") or "") or {}
        if number <= (total := totals.get(who["login"], NO_TOTAL))["up_to"] and "by_hand" not in built:
            built = {"agent": total["agent"], **built}
            if built["agent"].casefold() == total["agent"].casefold():
                built = {**built, "tokens": 0}  # those of all these changes are added up already
        if built:
            used.append({"by": who["login"], "places_added": added, **built})
    score = lambda person: (len(person["places_added"]), person["changes"])
    ranked = sorted(people.values(), key=score, reverse=True)
    scores = [score(person) for person in ranked]
    # Two people who have done the same have the same rank
    listed = [
        {
            "rank": scores.index(score(person)) + 1,
            **person,
            **made_with([each for each in used if each["by"] == person["name"]], totals),
        }
        for person in ranked
    ]
    return published(listed, agents(used, totals)), pictures


def made_with(used, totals):
    """The models that somebody used, the one in most changes first, and the tokens in the changes that say how many."""
    models = _models(used)
    found = {
        "models": [{key: value for key, value in model.items() if key != "places_added"} for model in models],
        "changes_with_models": sum(bool(_named(each)) for each in used),
        "by_hand": sum("by_hand" in each for each in used),
        **_tokens(used, totals),
    }
    return {key: value for key, value in found.items() if value}


def agents(used, totals):
    """Every agent, the one in most changes first, with its models. Changes made by hand are together, as if by an agent.

    A change that several agents made counts for each, with only the models that it ran itself."""
    groups = {}
    for each in used:
        for part in _parts(each):
            groups.setdefault((part.get("agent", "").casefold(), "by_hand" in part), []).append(part)
    found = []
    for (name, by_hand), changes in groups.items():
        about = {
            "agent": changes[0]["agent"] if name else None,
            "by_hand": by_hand,
            "people": len({each["by"] for each in changes}),
            "changes": len(changes),
            "changes_with_several_models": sum(len(_named(each)) > 1 for each in changes),
            "changes_with_models": sum("models" in each for each in changes),
            **_tokens(changes, totals),
            "models": _models(changes),
        }
        found.append({key: value for key, value in about.items() if value})
    return sorted(found, key=lambda agent: agent["changes"], reverse=True)


def _parts(each):
    """A change as one for each of its agents. Nobody knows how many of its tokens each used, so then neither gets them."""
    if "also" not in each:
        return [each]
    shared = {"by": each["by"], "places_added": each["places_added"]}
    before = {} if each.get("tokens", 1) else {"tokens": 0}  # in a total, which is all of the first agent's
    main, *also = history.parts(each)
    return [{**shared, **before, **main}, *({**shared, **part} for part in also)]


def _tokens(used, totals):
    """The tokens in these changes, and how many of them that is. A change with 0 is in the total for all that somebody did before."""
    counted = [each for each in used if "tokens" in each]
    before = {each["by"] for each in counted if not each["tokens"]}
    tokens = sum(each["tokens"] for each in counted) + sum(totals[name]["tokens"] for name in before)
    return {"tokens": tokens, "changes_with_tokens": len(counted)}


def _named(each):
    """The models of a change, each once, by what tells them apart. People don't all write a name with the same capitals."""
    found = {}
    for model in (model for part in history.parts(each) for model in part.get("models", [])):
        found.setdefault((model["model"].casefold(), model.get("version", "").casefold()), model)
    return found


def _models(used):
    """The models in these changes. One that two models made together counts for both."""
    names, changes, added = {}, Counter(), {}
    for each in used:
        for key, model in _named(each).items():
            names.setdefault(key, model)
            changes[key] += 1
            added.setdefault(key, []).extend(each["places_added"])
    return [{**names[key], "places_added": added[key], "changes": number} for key, number in changes.most_common()]


def _said():
    """What data/history.json says that pull requests were made with, by their numbers. It wins over what they say themselves."""
    corrections = read(HISTORY)
    other = {int(number): built for number, built in corrections.get("other_pulls", {}).items()}
    return other | {
        int(name.removeprefix("pull-")): said["built_using"]
        for place in corrections["places"].values()
        for name, said in place.items()
        if name.startswith("pull-") and "built_using" in said
    }


def published(people, agents=()):
    """The list, with what every one of our files says about itself."""
    whole = {
        **schema_link("contributors"),
        "url": f"{SITE}/contributors",
        "json_url": f"{SITE}/{NAME}",
        **LICENCE,
        "attribution": attribution(f"{SITE}/sources"),
        "contributors": people,
        "agents": [*agents],
    }
    return json.dumps(whole, ensure_ascii=False, separators=(",", ":")).encode()


def _merged():
    """Every pull request that was merged into main."""
    page, found = 1, []
    while True:
        some = history._ask(f"pulls?state=closed&base=main&sort=created&direction=asc&per_page={PAGE}&page={page}")
        found += [pull for pull in some if pull["merged_at"]]
        if len(some) < PAGE:
            return found
        page += 1


def _added():
    """The number of the pull request that added each place that there is, by the place's id."""
    if history._git("rev-parse", "--is-shallow-repository") == "true":
        raise Problem("Knowing who added each place needs all of git's history. Get the rest with: git fetch --unshallow")
    now, there, added = json.loads(renamed()), set(places()), {}
    folder = PLACES.relative_to(ROOT).as_posix()
    options = (
        "--first-parent",
        "--diff-merges=first-parent",
        "--find-renames",
        "--diff-filter=A",
        "--name-only",
        "--format=%x00%s",
    )
    for commit in history._git("log", *options, "--", folder).split("\0")[1:]:
        title, *paths = commit.splitlines()
        number = next((int(number) for match in history.MERGED.finditer(title) for number in match.groups() if number), None)
        for path in paths:
            slug, _, rest = path.removeprefix(f"{folder}/").partition("/")
            slug = now.get(slug, slug)
            if number and rest == "place.json" and slug in there:
                added[slug] = number  # they come newest first, so a place that was taken out for a while keeps its first
    return added


def _place(slug):
    address = f"{SITE}/place/{slug}"
    return {"id": slug, "name": place_list()[slug]["properties"]["name"], "url": address, "json_url": f"{address}.json"}


def _picture(address):
    """A small copy of somebody's picture, so that GitHub isn't told who looks at the page. Nothing if it can't be had."""
    from PIL import Image

    try:
        with Image.open(io.BytesIO(history._get(address)), formats=("JPEG", "PNG", "WEBP", "GIF")) as image:
            small = image.convert("RGBA").resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    except (OSError, ValueError) as error:
        print(f"{address} isn't on the contributors page. {error!r}", flush=True)
        return None
    kept = io.BytesIO()
    small.save(kept, "WEBP", quality=82, method=6)
    return kept.getvalue()
