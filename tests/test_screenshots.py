"""The screenshots that a pull request shows. The browser is left out, and GitHub is a folder."""

import subprocess

import pytest
from PIL import Image

from pipeline import screenshots
from pipeline.shapes import Problem


@pytest.fixture
def taken(monkeypatch, tmp_path):
    """What the map is asked for."""
    shots = []

    def pictures(slug, wanted, window):
        shots.append(wanted)
        return [Image.new("RGB", (window[0], window[1] - 90), "blue") for _ in wanted]

    monkeypatch.setattr(screenshots, "SCREENSHOTS", tmp_path / "screenshots")
    monkeypatch.setattr(screenshots, "pictures", pictures)
    return shots


def test_the_whole_place_comes_first_and_then_every_building(taken):
    page, found = screenshots.screenshots("giants-causeway")
    assert [path.name for path in found] == [
        "overview.jpg",
        "causeway-hotel.jpg",
        "causeway-school.jpg",
        "the-nook.jpg",
        "visitor-centre.jpg",
        "on-the-grand-causeway.jpg",
        "west-from-the-grand-causeway.jpg",
        "the-grand-causeway-from-the-side.jpg",
        "the-grand-causeway-from-above.jpg",
        "the-amphitheatre-from-the-cliffs.jpg",
    ]
    assert taken[0][0] == {} and all("eye" in shot for shot in taken[0][1:5]) and all("view" in shot for shot in taken[0][5:])
    assert {Image.open(path).size for path in found} == {screenshots.SIZE}
    text = page.read_text()
    assert text.startswith("![The whole of Giant's Causeway](overview.jpg)")
    assert "| ![Causeway Hotel](causeway-hotel.jpg)<br>Causeway Hotel | ![Causeway School](causeway-school.jpg)" in text


def test_one_building_can_be_taken_again(taken):
    whole, _ = screenshots.screenshots("giants-causeway")
    text = whole.read_text()
    page, found = screenshots.screenshots("giants-causeway", ["the-nook"])
    assert [path.name for path in found] == ["the-nook.jpg"] and page.read_text() == text
    with pytest.raises(Problem, match="There is no unicorn"):
        screenshots.screenshots("giants-causeway", ["unicorn"])


def test_the_pictures_are_on_github_but_not_in_the_branch(taken, monkeypatch, tmp_path):
    github, here = tmp_path / "someone" / "openheritage.git", tmp_path / "here"

    def git(*words, folder=here):
        return subprocess.run(["git", *words], cwd=folder, check=True, capture_output=True, text=True).stdout.strip()

    here.mkdir()
    github.mkdir(parents=True)
    git("init", "--bare", folder=github)
    git("init", "-b", "nook")
    for name, value in (("user.name", "A"), ("user.email", "a@example.org"), ("remote.origin.url", str(github))):
        git("config", name, value)
    git("commit", "--allow-empty", "-m", "The Nook")
    monkeypatch.setattr("pipeline.aside.ROOT", here)
    with pytest.raises(Problem, match="Take the pictures first"):
        screenshots.send("giants-causeway")
    screenshots.screenshots("giants-causeway")
    with pytest.raises(Problem, match="Push your work first"):
        screenshots.send("giants-causeway")
    git("push", "origin", "nook")
    for _ in range(2):  # and once more, after a change
        text = screenshots.send("giants-causeway").read_text()
    commit = text.partition("someone/openheritage/")[2].partition("/")[0]
    assert text.count(f"(https://raw.githubusercontent.com/someone/openheritage/{commit}/") == 10
    assert git("ls-tree", "--name-only", commit, folder=github).split()[0] == "causeway-hotel.jpg"
    assert git("rev-parse", "nook", folder=github) == git("rev-parse", "HEAD"), "the branch is as it was"
    assert git("status", "--porcelain") == ""


def test_a_name_cannot_break_the_table():
    assert screenshots.words(["All", "A | [b]"], ["overview.jpg", "a.jpg"]).endswith(
        "| ![A \\| \\[b\\]](a.jpg)<br>A \\| \\[b\\] |  |\n"
    )
