"""What openheritage.uk/data says has to be true, and every address on it has to work."""

import csv
import html
import io
import json
import re

import pytest
from pipeline.identifiers import as_tags
from pipeline.place import ROOT
from site_answers import HERE, ask

SITE = "https://openheritage.uk"


@pytest.fixture(scope="module")
def files(published):
    # Made from the shapes and the landscape, which take longer. All that matters here is that they are there.
    found = published | {f"{HERE}/model/{name}": {} for name in ("buildings.glb", "former-buildings.glb")}
    return found | {f"{HERE}/landscape/plants.geojson": {}, f"{HERE}/model/pages.json": None, f"{HERE}/model/page.json": None}


@pytest.fixture(scope="module")
def page(files):
    answer = ask(files, ["/data"])["/data"]
    assert answer["status"] == 200
    return answer["body"]


def test_every_address_on_the_page_works(files, page):
    links = set(re.findall(r'(?:href|src)="(/[^"#]*)"', page)) | set(re.findall(rf"{SITE}(/[^\s&\"'<)]+)", page))
    # The map and a place's sources are pages that Cloudflare fills in, which index.test.js covers
    pages = {link for link in map(html.unescape, links) if re.fullmatch(r"/place/clumber-park/[a-z-]+", link)}
    # Cloudflare serves what is in site/public/ without the Worker
    served = {link for link in map(html.unescape, links) if not (ROOT / "site" / "public" / link[1:]).is_file()} - pages - {"/mcp"}  # which answers programs, by POST
    assert {"/places.csv", f"/{HERE}/buildings.glb", f"/{HERE}/plants.geojson", "/schema/feature.json"} <= served
    assert {link: answer["status"] for link, answer in ask(files, served).items() if answer["status"] != 200} == {}
    for link in pages - {f"/{HERE}/sources"}:
        assert f"{HERE}/model/thing/{link.rsplit('/')[-1]}.json" in files
    ids = set(re.findall(r' id="([^"]+)"', page))
    assert set(re.findall(r'href="#([^"]+)"', page)) <= ids


def test_flat_data_is_offered_for_tables_only(files, page):
    links = [html.unescape(link) for link in re.findall(r'href="https://flatdata\.app/openheritage\.uk(/[^"]*)"', page)]
    assert {"/places.csv", "/places.geojson", "/nation/wales.json", f"/{HERE}/buildings.geojson"} <= set(links)
    assert not [link for link in links if link.endswith(".glb") or link == f"/{HERE}.json" or link.startswith("/organisation/")]
    assert {link: answer["status"] for link, answer in ask(files, set(links)).items() if answer["status"] != 200} == {}


def test_the_examples_of_evidence_are_true(files):
    known = lambda name: files[f"{HERE}/model/thing/{name}.json"]["properties"]["evidence"]
    assert known("chapel")["heights"]["basis"] == "measured"
    assert known("chapel")["start_date"]["basis"] == "recorded"
    assert known("former-clumber-house")["building:colour"]["basis"] == "photographs"
    assert known("former-clumber-house")["heights"]["basis"] == "guess"
    assert known("south-lodge")["details"]["basis"] == "typical"


def test_the_counts_and_examples_are_from_the_data(files, page):
    places = [f["properties"] for f in files["places.geojson"]["features"]]
    assert f"only 1 of {len(places):,} places have one" in page
    assert f"{sum('period' not in p for p in places):,} places don't have a <code>period</code>" in page
    for field in ("identifiers", "websites", "other_names"):
        assert re.search(rf"<code>{field}</code></td><td>[^<]+</td><td>{sum(field in p for p in places):,}<", page)
    first = json.loads(html.unescape(re.search(r"<code>({\s.*?)</code></pre>", page, re.S)[1]))
    assert first in files["places.geojson"]["features"]
    assert not re.search(r"undefined|NaN|\[object", page)


def test_the_spreadsheet_has_every_place(files):
    text = ask(files, ["/places.csv"])["/places.csv"]["body"]
    rows = list(csv.DictReader(io.StringIO(text.removeprefix("\ufeff"), newline="")))
    places = {f["id"]: f for f in files["places.geojson"]["features"]}
    assert len(rows) == len(places) and {row["id"] for row in rows} == set(places)
    elsewhere = {"organisations", "json_url", "old_ids", "identifiers", "area"}
    listed = {field for f in places.values() for field in f["properties"]} - elsewhere
    # A new field needs a column in site/worker/csv.js
    assert listed | {"listing", "wikidata", "osm", "area_site", "area_building", "area_model"} <= set(rows[0])
    for row in rows:
        place = places[row["id"]]
        facts = place["properties"]
        assert [float(row["longitude"]), float(row["latitude"])] == place["geometry"]["coordinates"]
        assert row["name"] == facts["name"] and row["description"] == facts["description"]
        for kind in ("site", "building", "model"):
            assert row[f"area_{kind}"] == str(facts.get("area", {}).get(kind, ""))
        ids = as_tags(facts)
        assert row["listing"] == "; ".join(ids.get("listing", []))
        assert (row["wikidata"], row["osm"]) == (ids.get("wikidata", ""), ids.get("osm", ""))
        assert row["operator"] == "; ".join(facts["operator"])
