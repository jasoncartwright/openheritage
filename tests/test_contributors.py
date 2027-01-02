"""Who has contributed, from a small repository of its own and a pretend GitHub."""

import io
import json
import subprocess

import pytest
from PIL import Image

from pipeline import contributors as c
from pipeline.schema import problems
from pipeline.shapes import Problem


@pytest.fixture
def merge(tmp_path, monkeypatch):
    """`merge` does what the button on GitHub does. Every answer from GitHub has two pull requests, so there are several."""
    pulls = []

    def git(*words):
        who = ["-c", "user.name=A", "-c", "user.email=a@example.org", "-c", "commit.gpgsign=false"]
        subprocess.run(["git", *who, *words], cwd=tmp_path, check=True, capture_output=True)

    def merge(login, *slugs, kind="User", merged=True, move=None, body=None):
        number = len(pulls) + 1
        git("switch", "-qc", f"branch-{number}")
        for slug in slugs:
            path = tmp_path / "places" / slug / "place.json"
            path.parent.mkdir(parents=True)
            path.write_text(f"All about {slug}, which is like no other place\n" * 5)
        if move:
            git("mv", *(f"places/{slug}" for slug in move))
        git("add", "-A")
        git("commit", "-q", "--allow-empty", "-m", "wip")
        git("switch", "-q", "main")
        if merged:
            git("merge", "-q", "--no-ff", "-m", f"Merge pull request #{number} from someone/branch", f"branch-{number}")
        user = {
            "login": login,
            "type": kind,
            "html_url": f"https://github.com/{login}",
            "avatar_url": f"https://a.example/{login}",
        }
        when = f"2026-12-{number:02}T10:00:00Z" if merged else None
        pulls.append({"number": number, "merged_at": when, "user": user if login else None, "body": body})

    def ask(path):
        page = int(path.rsplit("page=")[-1])
        return pulls[(page - 1) * 2 : page * 2]

    def get(address):
        if address.endswith("faceless"):
            raise OSError("Not there")
        picture = io.BytesIO()
        Image.new("RGB", (460, 460), "red").save(picture, "PNG")
        return picture.getvalue()

    git("init", "-qb", "main")
    git("commit", "-q", "--allow-empty", "-m", "Begin")
    monkeypatch.setattr(c, "PAGE", 2)
    monkeypatch.setattr(c, "ROOT", tmp_path)
    monkeypatch.setattr(c, "PLACES", tmp_path / "places")
    monkeypatch.setattr(c.history, "ROOT", tmp_path)
    monkeypatch.setattr(c, "HISTORY", tmp_path / "history.json")
    (tmp_path / "history.json").write_text('{"places": {}}')
    monkeypatch.setattr(c.history, "_ask", ask)
    monkeypatch.setattr(c.history, "_get", get)
    here = lambda: [path.name for path in (tmp_path / "places").glob("*")]
    monkeypatch.setattr(c, "places", here)
    monkeypatch.setattr(c, "place_list", lambda: {slug: {"properties": {"name": slug.title()}} for slug in here()})
    monkeypatch.setattr(c, "renamed", lambda: b'{"old": "new"}')
    return merge


def listed():
    whole, pictures = c.contributors()
    whole = json.loads(whole)
    assert problems(whole, "published-contributors") == []
    return whole["contributors"], pictures


def test_places_count_first_and_then_changes(merge):
    merge("busy")
    merge("busy")
    merge("Maker", "castle", "chapel")
    merge("faceless")
    merge("equal")
    people, pictures = listed()
    assert [(p["rank"], p["name"], p["changes"]) for p in people] == [
        (1, "Maker", 1),
        (2, "busy", 2),
        (3, "equal", 1),
        (3, "faceless", 1),
    ]
    assert sorted(place["id"] for place in people[0]["places_added"]) == ["castle", "chapel"]
    assert people[1]["latest"] == "2026-12-02"
    assert people[0]["picture"].endswith("/contributor/maker.webp") and "picture" not in people[3]
    assert Image.open(io.BytesIO(pictures["contributor/maker.webp"])).size == (96, 96)


def test_bots_deleted_accounts_and_what_was_turned_down_are_left_out(merge):
    merge("helper[bot]", "castle", kind="Bot")
    merge("claude")
    merge(None)
    merge("hopeful", merged=False)
    assert listed() == ([], {})


def test_a_place_counts_for_whoever_added_it_and_not_for_whoever_moved_it(merge):
    merge("first", "old")
    merge("second", move=("old", "new"))
    people, _ = listed()
    assert {p["name"]: [place["id"] for place in p["places_added"]] for p in people} == {"first": ["new"], "second": []}


def built(*lines):
    return "\n".join(["## Built using", "", *lines, "", "## Next"])


OPUS = ("Agent: Claude Code", "Model: Claude Opus", "Version: 5.6")
SONNET = ("Agent: claude code", "Model: Claude Sonnet", "Version: 5.6")


def test_the_models_agents_and_tokens_are_added_up(merge, tmp_path):
    merge("maker", "castle", body=built(*OPUS, "Tokens: 1,000"))
    merge("maker", "chapel", body=built(*SONNET, "Model: Claude Opus", "Version: 5.6", "Tokens: 500"))
    merge("maker", body="Nothing about it")
    merge("other", body=built(*SONNET))
    merge("other", body=built("By hand"))
    merge("other", body=built("Agent: Claude Code", "Model: Claude Opus", "Version: 5.6"))
    merge("claude", body=built(*OPUS, "Tokens: 9"))  # it is left out of the list, so what it used is too
    corrected = {"agent": "Codex", "models": [{"model": "GPT"}], "tokens": 7}
    (tmp_path / "history.json").write_text(
        json.dumps({"places": {"castle": {"pull-6": {"built_using": corrected}, "commit-1": {}}}})
    )
    (maker, other), _ = listed()
    opus, sonnet = ({"model": f"Claude {name}", "version": "5.6"} for name in ("Opus", "Sonnet"))
    assert maker["models"] == [{**opus, "changes": 2}, {**sonnet, "changes": 1}]
    assert (maker["tokens"], maker["changes_with_tokens"], maker.get("by_hand")) == (1500, 2, None)
    assert (other["tokens"], other["changes_with_tokens"], other["by_hand"], other["changes"]) == (7, 1, 1, 3)
    code, *rest = json.loads(c.contributors()[0])["agents"]
    models = code.pop("models")
    assert code == {
        "agent": "claude code",
        "people": 2,
        "changes": 3,
        "changes_with_several_models": 1,
        "changes_with_models": 3,
        "tokens": 1500,
        "changes_with_tokens": 2,
    }
    assert {m["model"]: (m["changes"], [place["id"] for place in m["places_added"]]) for m in models} == {
        "Claude Opus": (2, ["chapel", "castle"]),
        "Claude Sonnet": (2, ["chapel"]),
    }
    assert sorted((agent.get("agent"), agent.get("by_hand"), agent["changes"]) for agent in rest if agent.get("agent")) == [
        ("Codex", None, 1)
    ]
    assert {"by_hand": True, "people": 1, "changes": 1} in rest


def test_a_version_can_be_corrected_for_a_change_without_a_place(merge, tmp_path):
    short = built("Agent: Codex", "Model: GPT", "Version: 6")
    merge("maker", body=short)
    merge("maker", "castle", body=built("Agent: Codex", "Model: GPT", "Version: 6.3"))
    merge("maker", body=short)
    full = {"model": "GPT", "version": "6.3"}
    corrections = {"format": 1, "other_pulls": {"1": {"agent": "Codex", "models": [full]}}, "places": {}}
    assert problems(corrections, "history") == []
    (tmp_path / "history.json").write_text(json.dumps(corrections))
    (maker,), _ = listed()
    assert maker["models"] == [{**full, "changes": 2}, {"model": "GPT", "version": "6", "changes": 1}]
    (codex,) = json.loads(c.contributors()[0])["agents"]
    assert codex["models"][0] == {**full, "changes": 2, "places_added": maker["places_added"]}


def test_the_total_for_somebodys_earlier_changes_is_used_in_place_of_what_they_say(merge, tmp_path):
    merge("maker", body=built(*OPUS, "Tokens: 1,000"))
    merge("maker", body="Nothing about it")
    merge("maker", body=built("By hand"))
    merge("maker", body=built("Agent: Codex", "Tokens: 30"))
    merge("maker", body=built(*OPUS, "Tokens: 200"))
    merge("other", body=built(*OPUS))
    total = {"up_to": 4, "agent": "Claude Code", "tokens": 5000}
    (tmp_path / "history.json").write_text(json.dumps({"people": {"maker": total}, "places": {}}))
    (maker, other), _ = listed()
    assert (maker["tokens"], maker["changes_with_tokens"], maker["models"][0]["changes"]) == (5230, 4, 2)
    assert "tokens" not in other
    code = json.loads(c.contributors()[0])["agents"][0]
    assert (code["agent"], code["tokens"], code["changes_with_tokens"], code["changes"]) == ("Claude Code", 5200, 3, 4)
    assert code["changes_with_models"] == 3


def test_a_change_by_two_agents_counts_for_both_with_their_own_models(merge):
    merge("maker", "villa", body=built(*OPUS, "Agent: Codex", "Model: GPT", "Tokens: 900"))
    (maker,), _ = listed()
    assert [model["model"] for model in maker["models"]] == ["Claude Opus", "GPT"]
    assert (maker["tokens"], maker["changes_with_models"]) == (900, 1)
    used = json.loads(c.contributors()[0])["agents"]
    assert [(a["agent"], a["changes"], [(m["model"], len(m["places_added"])) for m in a["models"]]) for a in used] == [
        ("Claude Code", 1, [("Claude Opus", 1)]),
        ("Codex", 1, [("GPT", 1)]),
    ]
    assert not any("tokens" in agent or "changes_with_several_models" in agent for agent in used)


def test_an_agent_with_several_names_is_one_and_a_vague_name_is_none(merge):
    merge("maker", body=built("Agent: Codex"))
    merge("maker", body=built("Agent: OpenAI Codex"))
    merge("other", body=built("Agent: AI-assisted"))
    listed()
    assert json.loads(c.contributors()[0])["agents"] == [{"agent": "Codex", "people": 1, "changes": 2}]


def test_it_is_not_worked_out_from_part_of_the_history(monkeypatch):
    monkeypatch.setattr(c.history, "_git", lambda *words: "true")
    with pytest.raises(Problem, match="unshallow"):
        c._added()
