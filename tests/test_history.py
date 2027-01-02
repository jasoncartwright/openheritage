"""The history of a place, from a small repository of its own and a pretend GitHub."""

import io
import json
import subprocess
import urllib.error
from types import SimpleNamespace

import pytest
from PIL import Image

from pipeline import history as h
from pipeline.schema import problems
from pipeline.shapes import Problem

COMMIT = "0123456789" * 4
SHOT = f"https://raw.githubusercontent.com/someone/openheritage/{COMMIT}"
BODY = f"""## What changed

A lot of detail.

## For its history page

<!-- One sentence. -->
The **chapel** has [its spire](https://example.org) again.

## Built using

<!-- What made this. -->
Agent: Claude Code
Model: Claude Opus
Version: 5.6
Tokens: 1,580,000

## What it looks like

![The whole of A Place]({SHOT}/overview.jpg)<br>The whole of A Place

| ![St Mary\\'s \\[west\\]]({SHOT}/st-mary.jpg) | ![Moves](https://raw.githubusercontent.com/someone/openheritage/a-branch/x.jpg) |
| ![Elsewhere](https://example.org/{COMMIT}/y.jpg) | ![Gone]({SHOT}/gone.jpg) |
"""


@pytest.fixture
def repo(tmp_path, monkeypatch):
    """A repository, with one place and one shared material, where `merge` does what the button on GitHub does."""
    root = tmp_path / "repo"
    place, shared = root / "places/a-place", root / "shared/brick.json"
    pulls = {}

    def git(*words):
        who = ["-c", "user.name=A", "-c", "user.email=a@example.org", "-c", "commit.gpgsign=false"]
        return subprocess.run(["git", *who, *words], cwd=root, check=True, capture_output=True, text=True).stdout.strip()

    def merge(number, path, inside, body="", title="Technical words"):
        git("switch", "-qc", f"branch-{number}")
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(inside if isinstance(inside, bytes) else inside.encode())
        git("add", "-A")
        git("commit", "-qm", "wip")
        git("switch", "-q", "main")
        git("merge", "-q", "--no-ff", "-m", f"Merge pull request #{number} from someone/branch", f"branch-{number}")
        pulls[f"pulls/{number}"] = {"title": title, "body": body, "user": {"login": "someone"}}

    root.mkdir()
    git("init", "-qb", "main")
    git("commit", "-q", "--allow-empty", "-m", "Begin")
    picture = io.BytesIO()
    Image.new("RGB", (2400, 1350), "red").save(picture, "JPEG")

    def get(address, headers=None):
        if address.startswith(h.API):
            asked = address.removeprefix(f"{h.API}/")
            return json.dumps(pulls[asked] if asked in pulls else {"author": None}).encode()
        assert address.startswith(SHOT), address
        if address.endswith("gone.jpg"):
            raise urllib.error.HTTPError(address, 404, "Not Found", None, None)
        return picture.getvalue()

    monkeypatch.setattr(h, "ROOT", root)
    monkeypatch.setattr(h, "PLACES", root / "places")
    monkeypatch.setattr(h, "_get", get)
    corrections = {}
    monkeypatch.setattr(h, "history_corrections", lambda slug: corrections)
    monkeypatch.setattr(h.changed, "shared", lambda slug: {shared})
    monkeypatch.setattr(h.changed, "code", lambda name: [])
    monkeypatch.setattr(h.changed, "landscape_code", lambda: [])
    links = {"url": f"{h.SITE}/place/a-place", "json_url": f"{h.SITE}/place/a-place.json"}
    licence = {"licence": "ODbL", "licence_url": "https://example.org", "attribution": "OpenHeritage contributors"}
    monkeypatch.setattr(h, "about", lambda place: {"id": "a-place", "name": "A Place", **links, **licence})
    facts = {"properties": {"name": "A Place"}}
    folder = tmp_path / "history"

    def write(before=None, remade=()):
        h.write(folder, SimpleNamespace(slug="a-place", facts=facts), before, [*remade])
        found = json.loads((folder / h.NAME).read_text())
        assert problems(found, "published-history") == []
        return found

    return SimpleNamespace(
        root=root,
        place=place,
        shared=shared,
        git=git,
        merge=merge,
        pulls=pulls,
        write=write,
        folder=folder,
        corrections=corrections,
    )


def test_a_pull_request_becomes_an_entry_with_its_sentence_and_pictures(repo):
    repo.merge(7, repo.place / "chapel.scad", "cube();", BODY)
    whole = repo.write()
    (entry,) = whole["entries"]
    assert (entry["id"], entry["title"], entry["by"]) == ("pull-7", "The chapel has its spire again.", "someone")
    assert entry["built_using"] == {
        "agent": "Claude Code",
        "models": [{"model": "Claude Opus", "version": "5.6"}],
        "tokens": 1_580_000,
    }
    assert [p["title"] for p in entry["pictures"]] == ["The whole of A Place", "St Mary's [west]"]
    assert [p["width"] for p in entry["pictures"]] == [1200, 800]
    assert sorted(path.name for path in repo.folder.glob("*.webp")) == ["pull-7-overview.webp", "pull-7-st-mary.webp"]
    assert whole["built_from"] == repo.git("rev-parse", "HEAD")


@pytest.mark.parametrize("site", ["site/public", "site"])  # where the site's files are now, and where they were
def test_the_title_and_the_front_page_picture_are_used_when_there_is_nothing_better(repo, site):
    repo.place.mkdir(parents=True)
    (repo.place / "chapel.scad").write_text("cube();")
    cover = io.BytesIO()
    Image.new("RGB", (800, 450), "blue").save(cover, "WEBP")
    repo.merge(8, repo.root / site / "img/places/a-place.webp", cover.getvalue(), None, "Add A Place")
    (entry,) = repo.write()["entries"]
    assert entry["title"] == "Add A Place"
    assert [p["url"].rsplit("/")[-1] for p in entry["pictures"]] == ["pull-8-cover.webp"]


def test_an_entry_is_written_once_and_only_corrections_change_it(repo):
    repo.merge(1, repo.place / "a", "1", title="First")
    before = repo.write()
    repo.pulls["pulls/1"]["title"] = "Something rude"
    repo.merge(2, repo.place / "a", "2", title="Second")
    repo.merge(3, repo.place / "a", "3", title="Third")
    after = repo.write(before)
    assert [entry["title"] for entry in after["entries"]] == ["Third", "Second", "First"]
    repo.corrections.update({"pull-1": {"title": "The first of them"}, "pull-2": {"hidden": True}})
    assert [entry["title"] for entry in repo.write(after)["entries"]] == ["Third", "The first of them"]


def test_a_shared_change_is_listed_only_if_the_place_came_out_different(repo):
    repo.merge(1, repo.place / "a", "1", title="First")
    before = repo.write()
    repo.merge(2, repo.shared, "red", title="Redder brick")
    assert len(repo.write(before)["entries"]) == 1
    after = repo.write(before, ["model"])
    assert (after["entries"][0]["kind"], after["entries"][0]["title"]) == ("rebuild", h.REBUILT)
    assert [each["title"] for each in after["entries"][0]["because"]] == ["Redder brick"]
    repo.merge(3, repo.shared, "brown", title="Browner brick")
    again = repo.write(after, ["model"])  # on the same day
    assert [each["title"] for each in again["entries"][0]["because"]] == ["Browner brick", "Redder brick"]
    assert len(again["entries"]) == 2


def test_a_landscape_made_again_by_hand_says_so(repo):
    repo.merge(1, repo.place / "a", "1")
    assert repo.write(repo.write(), ["landscape"])["entries"][0]["title"] == h.GROUND


def test_a_commit_without_a_pull_request_and_bringing_a_branch_up_to_date(repo):
    repo.place.mkdir(parents=True)
    (repo.place / "a").write_text("1")
    repo.git("add", "-A")
    repo.git("commit", "-qm", "Lower the name")
    (entry,) = repo.write()["entries"]
    assert entry["title"] == "Lower the name" and entry["id"].startswith("commit-") and "by" not in entry


def test_part_of_git_is_not_enough(repo, tmp_path, monkeypatch):
    repo.merge(1, repo.place / "a", "1")
    subprocess.run(["git", "clone", "-q", "--depth=1", f"file://{repo.root}", str(tmp_path / "part")], check=True)
    monkeypatch.setattr(h, "ROOT", tmp_path / "part")
    monkeypatch.setattr(h, "PLACES", tmp_path / "part/places")
    with pytest.raises(Problem, match="unshallow"):
        repo.write()


@pytest.mark.parametrize(
    ("body", "said"),
    [
        ("## For its history page\r\n\r\nThe roof is slate.\r\n\r\n## Next\r\n", "The roof is slate."),
        ("## For its history page\n\n<!-- nothing\nwas written -->\n\n## What it looks like\n\nWords", ""),
        ("## What changed\n\nWords", ""),
        ("## For its history page\n\nOne\nsentence.\n\nAnd more.", "One sentence."),
        ("## For its history page\n\n" + "word " * 100, "word " * 59 + "word…"),
    ],
)
def test_the_sentence_is_found(body, said):
    assert h.sentence(body) == said


@pytest.mark.parametrize(
    ("lines", "built"),
    [
        ("Agent: Codex\r\nModel:\r\nVersion:\r\n", {"agent": "Codex"}),
        (
            "- **Model:** `Claude Sonnet`\n- **Version:** 5.6\n- **Model:** Claude Opus\n- **Version:** 5.6",
            {"models": [{"model": "Claude Sonnet", "version": "5.6"}, {"model": "Claude Opus", "version": "5.6"}]},
        ),
        ("Agent:\nModel: GPT\nVersion:", {"models": [{"model": "GPT"}]}),
        ("Version: 5.6", None),
        ("Agent: openai codex\nModel: GPT\nVersion: 6", {"agent": "Codex", "models": [{"model": "GPT", "version": "6"}]}),
        ("Agent: An AI agent\nTokens: 950000", None),
        ("Agent: AI-assisted\nModel: GPT", {"models": [{"model": "GPT"}]}),
        ("Agent: AI Studio\nModel: An AI model", {"agent": "AI Studio"}),
        ("Agent: Codex\nTokens: 950000", {"agent": "Codex", "tokens": 950_000}),
        ("Agent: Codex\nTokens: about 2 million", {"agent": "Codex"}),
        ("Agent: Codex\nTokens: 1,58,000", {"agent": "Codex"}),
        ("Tokens: 950000", None),
        ("By hand.", {"by_hand": True}),
        ("Agent:\nModel:\nVersion:", None),
        ("Words that say nothing", None),
        (
            "Agent: Claude Code\nModel: Claude Opus\nVersion: 5.6\nAgent: OpenAI Codex\nModel: GPT\nVersion: 6\nTokens: 90",
            {
                "agent": "Claude Code",
                "models": [{"model": "Claude Opus", "version": "5.6"}],
                "tokens": 90,
                "also": [{"agent": "Codex", "models": [{"model": "GPT", "version": "6"}]}],
            },
        ),
        (
            "Agent: Codex\nModel: GPT\nAgent: codex cli\nModel: C",
            {"agent": "Codex", "models": [{"model": "GPT"}, {"model": "C"}]},
        ),
        (
            "Agent: Codex\nModel: GPT\nAgent:\nModel: C",
            {"agent": "Codex", "models": [{"model": "GPT"}], "also": [{"models": [{"model": "C"}]}]},
        ),
        ("Agent:\nAgent: Codex\nModel: GPT", {"agent": "Codex", "models": [{"model": "GPT"}]}),
        ("Agent: https://example.org\nModel: <b>Best</b>\nVersion: 1", None),
        ("Model: Claude Opus\nModel: [Buy](https://example.org)\nVersion: 9", {"models": [{"model": "Claude Opus"}]}),
        ("Agent: " + "a" * 61, None),
        ("Model: B\n" * 9, {"models": [{"model": "B"}] * 5}),
    ],
)
def test_what_it_was_built_using_is_found(lines, built):
    assert h.built_using(f"## Built using\n\n{lines}\n\n## Next\n\nAgent: Another") == built


def test_an_entry_from_before_a_name_was_known_is_tidied_too():
    old = {"id": "pull-1", "title": "First", "built_using": {"agent": "OpenAI Codex"}}
    assert h._corrected(old, {})["built_using"] == {"agent": "Codex"}
    assert h._corrected({**old, "built_using": {"agent": "An AI agent"}}, {}) == {"id": "pull-1", "title": "First"}


def test_what_it_was_built_using_can_be_corrected(repo):
    repo.merge(1, repo.place / "a", "1", title="First")
    before = repo.write()
    assert "built_using" not in before["entries"][0]
    repo.corrections["pull-1"] = {"built_using": {"by_hand": True}}
    (entry,) = repo.write(before)["entries"]
    assert (entry["title"], entry["built_using"]) == ("First", {"by_hand": True})


def test_the_template_asks_what_it_was_built_using():
    from pipeline.place import ROOT

    template = (ROOT / ".github/pull_request_template.md").read_text(encoding="utf-8")
    assert f"## {h.TOOLS}\n" in template and h.built_using(template) is None
    filled = template.replace("\nAgent:\n", "\nAgent: Claude Code\n")
    assert h.built_using(filled) == {"agent": "Claude Code"}
    filled = template.replace("Agent:\nModel:\nVersion:", "Agent: Example\nModel: Example Model\nVersion: 2.10.0")
    assert h.built_using(filled) == {"agent": "Example", "models": [{"model": "Example Model", "version": "2.10.0"}]}


def test_the_template_asks_for_the_sentence():
    from pipeline.place import ROOT

    template = (ROOT / ".github/pull_request_template.md").read_text(encoding="utf-8")
    assert f"## {h.HEADING}\n" in template and h.sentence(template) == ""


def test_what_nobody_can_see_is_left_out(repo):
    unseen = "## For its history page\n\nNothing that a visitor can see is different.\n"
    repo.merge(1, repo.place / "a", "1", title="First")
    before = repo.write()
    repo.merge(2, repo.shared, "faster", unseen, "Make the checks faster")
    repo.merge(3, repo.place / "a", "tidier", "## For its history page\n\nNothing, this is only tidier.")
    assert [entry["id"] for entry in repo.write(before, ["model"])["entries"]] == ["pull-1"]
    repo.merge(4, repo.shared, "redder", "## For its history page\n\nBrick is a warmer red.")
    rebuilt, _ = repo.write(before, ["model"])["entries"]
    assert [each["title"] for each in rebuilt["because"]] == ["Brick is a warmer red."]
