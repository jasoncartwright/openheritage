"""The photographs for whoever draws a place."""

import csv
import io
import json

import pytest
from PIL import Image

from pipeline import for_agents
from pipeline.shapes import Problem

ROW = {
    "place": "clumber-park",
    "id": "commons-1",
    "title": "The chapel",
    "creator": "A Person",
    "year": "",
    "license": "CC-BY-SA-4.0",
    "source": "https://commons.wikimedia.org/wiki/File:A.jpg",
    "width": "1",
    "height": "1",
    "longitude": "",
    "latitude": "",
    "rank": "2",
}


class Bucket(dict):
    def names(self, start):
        return {name: "" for name in self if name.startswith(start)}

    def picture(self, name):
        return self.get(name)

    def write(self, name, body, cache):
        self[name] = body


@pytest.fixture
def leave(tmp_path, monkeypatch):
    """Leaves rows in a commit that isn't one, and gives its name."""
    monkeypatch.setattr(for_agents, "PACKED", tmp_path / "packed")
    monkeypatch.setattr(for_agents, "_shown", lambda: {"clumber-park": [ROW | {"id": "commons-9"}]})
    left = {}

    def git(what, *words):
        return left[words[0].partition(":")[2]].read_bytes() if what == "show" else b""

    def leave(bucket, *given):
        for row in given:
            Image.new("RGB", (1200, 600), "red").save(tmp_path / row["id"], "JPEG")
        (tmp_path / "table.csv").write_text(for_agents._text(given, list(ROW)), encoding="utf-8")
        left.update(for_agents.pack(tmp_path, tmp_path / "table.csv"))
        bucket.update({for_agents._name(row): b"" for row in given})
        return "a" * 40

    monkeypatch.setattr(for_agents, "_git", git)
    return leave


def test_they_are_listed_after_those_on_the_page(leave):
    bucket = Bucket()
    assert for_agents.publish(bucket, leave(bucket, ROW), "", "") == 1
    assert for_agents.publish(bucket, leave(bucket, ROW, ROW | {"id": "commons-2", "rank": "1"}), "", "") == 2
    listed = list(csv.DictReader(io.StringIO(bucket["place/clumber-park/photo/photos.csv"].decode())))
    assert [row["id"] for row in listed] == ["commons-9", "commons-2", "commons-1"]
    assert listed[0]["address"] == "https://files.openheritage.uk/place/clumber-park/photo/commons-9.webp"
    assert listed[1]["address"] == "https://files.openheritage.uk/place/clumber-park/photo/commons-2.webp"
    assert (listed[1]["width"], listed[1]["height"], listed[1]["creator"]) == ("960", "480", "A Person")
    assert [row["shown"] for row in listed] == ["yes", "", ""]


def test_a_photograph_of_another_building_leaves_the_table(leave, monkeypatch):
    bucket = Bucket()
    for_agents.publish(bucket, leave(bucket, ROW), "", "")
    monkeypatch.setitem(for_agents.OTHERS, "clumber-park", {"commons-1"})
    for_agents.publish(bucket, leave(bucket, ROW | {"id": "commons-2"}), "", "")
    listed = list(csv.DictReader(io.StringIO(bucket["place/clumber-park/photo/photos.csv"].decode())))
    assert [row["id"] for row in listed] == ["commons-9", "commons-2"]


@pytest.mark.parametrize(
    "wrong",
    [{"place": "../model"}, {"license": "CC-BY-NC-4.0"}, {"creator": ""}, {"source": "https://example.org/"}, {"rank": "x"}],
)
def test_nothing_is_listed_if_a_line_is_wrong(leave, wrong):
    bucket = Bucket()
    with pytest.raises(Problem):
        for_agents.publish(bucket, leave(bucket, ROW, ROW | {"id": "commons-2"} | wrong), "", "")
    assert not [name for name in bucket if name.endswith(".csv")]


def test_a_picture_that_was_not_sent_is_not_listed(leave):
    with pytest.raises(Problem, match="aren't there"):
        for_agents.publish(Bucket(), leave({}, ROW), "", "")


def test_all_that_are_there_are_counted_once(leave):
    others = ("clumber-park/photo/commons-9.webp", "clumber-park/photo/commons-9-small.webp", "kew-palace/photo/commons-1.webp")
    bucket = Bucket({f"place/{name}": b"" for name in others})
    for_agents.publish(bucket, leave(bucket, ROW), "", "")
    assert json.loads(bucket["photo-count.json"]) == {"photos": 2}


def test_a_commit_has_a_whole_name(leave):
    with pytest.raises(Problem):
        for_agents.publish(Bucket(), "--upload-pack=x", "", "")


def test_a_photograph_from_straight_above_is_the_size_that_its_line_says(tmp_path, monkeypatch):
    monkeypatch.setattr(for_agents, "AERIAL", tmp_path / "aerial.csv")
    monkeypatch.setattr(for_agents, "_signer", lambda: None)
    sent = []
    monkeypatch.setattr(for_agents, "_put", lambda *given: sent.append((given[0], given[3])))
    (tmp_path / "aerial.csv").write_text("place,resolution,across\nclumber-park,0.2,400\n", encoding="utf-8")
    Image.new("RGB", (2000, 2000)).save(tmp_path / "clumber-park.tif")
    assert for_agents.send_aerial(tmp_path) == 1
    assert sent == [("/place/clumber-park/aerial.tif", "image/tiff")]
    Image.new("RGB", (1000, 1000)).save(tmp_path / "clumber-park.tif")
    with pytest.raises(Problem, match="1000 pixels across"):
        for_agents.send_aerial(tmp_path)
    (tmp_path / "clumber-park.tif").unlink()
    with pytest.raises(Problem, match="There is no"):
        for_agents.send_aerial(tmp_path)
    assert len(sent) == 1
