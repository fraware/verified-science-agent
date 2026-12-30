"""Check both the new decisions and the costs of withheld links."""

import csv
import json
from pathlib import Path

from vsa import reading
from vsa.alignment import align
from vsa.cli import main


def test_context_uses_source_order_and_keeps_alternatives():
    regions = [
        dict(page=1, line=25, name="Table 1", id=0),
        dict(page=1, line=32, name="Table 2", id=1),
    ]
    leads = [
        dict(
            region=i,
            explicit_reference=False,
            previous_reference=False,
            shared_numbers=[],
            shared_terms=[],
        )
        for i in [0, 1]
    ]
    anchor = dict(page=1, lines=[2, 3], references=["Table 2"], text="Earlier", leads=[])
    query = dict(page=1, lines=[10, 11], references=[], text="Later", leads=leads)

    def decide():
        doc = dict(regions=regions, claims=[anchor, query])
        return align(doc, dict(claims=[query]))["claims"][0]

    assert decide()["leads"][0]["region"] == 1 and leads[0]["region"] == 0
    assert decide()["context_line"] == 3
    regions[0]["line"] = 7
    assert decide()["alignment"] == "abstained" and decide()["unranked_leads"] == leads
    regions[0]["line"] = 25
    query["page"] = 2
    assert decide()["leads"] == []
    query["page"] = 1
    anchor["references"].append("Table 1")
    assert decide()["leads"] == []
    leads[0]["explicit_reference"] = True
    assert decide()["alignment"] == "reference" and decide()["leads"][0]["region"] == 0


def test_cli(tmp_path, monkeypatch):
    path = tmp_path / "result.json"
    args = [
        "locate",
        "example.pdf",
        "--out",
        str(path),
        "--contextual",
        "--reading-order",
        "--max-claims",
        "1",
    ]
    assert main(args) == 2
    doc = reading.locate("Accuracy increased in Table 2.\nTable 2: Accuracy")
    monkeypatch.setattr(reading, "extract", lambda _: doc)
    assert main(args + ["--triage"]) == 0
    result = json.loads(path.read_bytes())
    assert result["alignment_policy"] == "vsa.context.v1"
    assert result["claims"][0]["alignment"] == "reference"


def test_recount():
    root = Path(__file__).resolve().parents[1] / "research/independent"

    def read(path):
        with path.open(encoding="utf-8") as f:
            return list(csv.DictReader(f))

    prior = {r["id"]: r for r in read(root / "triage/triage.csv")}
    rows = read(root / "alignment/queries.csv")
    report = json.loads((root / "alignment/report.json").read_bytes())
    assert len(rows) == len(prior) == 221 and {r["id"] for r in rows} == prior.keys()
    assert (
        report["reviewed"]
        == sum(int(r["budget"]) for r in read(root / "recovery/volume.csv"))
        == 2561
    )
    for r in rows:
        old = prior[r["id"]]
        assert (r["paper"], r["target"], r["prior"]) == (old["paper"], old["target"], old["new"])
        assert int(r["hit"]) == (r["selected"] == r["target"])
        assert int(r["old_hit"]) == (r["prior"] == r["target"])
    assert report["contextual"]["hits"] == sum(int(r["hit"]) for r in rows) == 91
    assert report["contextual"]["returned"] == sum(bool(r["selected"]) for r in rows) == 96
    assert sum(r["reason"] == "abstained" for r in rows) == 9
    assert sum(r["hit"] > r["old_hit"] for r in rows) == 13
    assert sum(r["hit"] < r["old_hit"] for r in rows) == 3
