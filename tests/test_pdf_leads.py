import csv
import json
import subprocess
from collections import Counter
from pathlib import Path

from vsa.cli import main
from vsa.locate import locate
from vsa.support import evaluate

STUDY = Path(__file__).resolve().parents[1] / "examples/study"


def test_binding_and_no_self_match():
    result = locate(
        "Loss improved by 17% in Table 2.\nTable 1: Training\nBase   0.30\fTable 2: Loss\nModel   0.21"
    )
    assert result["status"] == "unreviewed"
    leads = result["claims"][0]["leads"]
    assert leads[0]["explicit_reference"] and leads[0]["region"] == 1
    assert all("17" not in lead["shared_numbers"] for lead in leads)
    assert result["regions"][1]["page"] == 2
    assert locate("Loss increased 11%.")["claims"][0]["leads"] == []


def test_pdf_cli(tmp_path, monkeypatch):
    pdf = tmp_path / "a.pdf"
    out = tmp_path / "out.json"
    args = ["locate", str(pdf), "--out", str(out)]
    pdf.write_bytes(b"invalid")
    assert main(args) == 2
    pdf.write_bytes(b"%PDF-1.6")
    monkeypatch.setattr(
        subprocess, "run", lambda *a, **kw: subprocess.CompletedProcess([], 0, b"\f")
    )
    assert main(args) == 2
    monkeypatch.setattr(
        subprocess,
        "run",
        lambda *a, **kw: subprocess.CompletedProcess([], 0, b"Loss improved 20%."),
    )
    assert main(args) == 0
    assert main(args) == 2
    assert len(json.loads(out.read_text())["claims"]) == 1


def test_study_consistency():
    inventory = json.loads((STUDY / "inventory.json").read_text())
    doc = json.loads((STUDY / "papers.json").read_text())
    assert len(inventory["pdfs"]) == 10
    assert {e["url"].split("/")[-1] for e in doc["evidence"]} == set(inventory["pdfs"])
    assert {r["id"]: r["status"] for r in evaluate(doc)["results"]} == inventory[
        "manual_predicates"
    ]
    scores = json.loads((STUDY / "scores.json").read_text())
    with (STUDY / "predictions.csv").open() as stream:
        rows = list(csv.DictReader(stream))
    assert len(rows) == len({r["id"] for r in rows}) == 1224
    for field in ("paper", "group"):
        assert len({(r[field], r["fold"]) for r in rows}) == len({r[field] for r in rows})
    for key, score in scores["scores"].items():
        counts = Counter((int(r["gold"]), int(r[key])) for r in rows)
        assert score["confusion"] == [[counts[i, j] for j in range(3)] for i in range(3)]
        assert score["correct"] == sum(counts[i, i] for i in range(3))
    assert scores["changed_on_swap"] == sum(r["paired"] != r["swapped"] for r in rows)
