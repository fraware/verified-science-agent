"""Regression cases for reading-order recovery and the fixed-workload evaluation."""

import csv
import json
import subprocess
from pathlib import Path

import pytest

from vsa.cli import main
from vsa.reading import locate, shortlist

STUDY = Path(__file__).resolve().parents[1] / "research" / "independent"


def test_multiline_and_provenance():
    text = (
        "We observed a gain of 4.5%\nfor both groups in Fig. 2. Loss decreased 3%.\n"
        "Table 1: Unrelated performance\nModel 1.0\fFigure 2: Validation gain\nMethod 4.5%"
    )
    doc = locate(text)
    first, second = doc["claims"]
    assert doc["status"] == "unreviewed"
    assert first["lines"] == [1, 2] and second["lines"] == [2, 2]
    assert first["references"] == ["Figure 2"]
    assert first["leads"][0]["region"] == 1 and first["leads"][0]["explicit_reference"]
    assert second["leads"][0]["previous_reference"]
    assert "3" not in second["leads"][1]["shared_numbers"]
    assert doc["regions"][1]["page"] == 2
    assert len(shortlist(doc, 1)["claims"]) == 1 and len(doc["claims"]) == 2


def test_caption_and_page_boundaries():
    doc = locate(
        "The model performs better than expected in\nTable 1. Results improved again.\f"
        "We observe markedly lower variance.\nTable 1: Comparison"
    )
    assert len(doc["regions"]) == 1
    assert doc["claims"][0]["text"].endswith("Table 1.")
    assert not doc["claims"][-1]["preceding"]
    assert not locate("Background and motivation for our study.")["claims"]
    assert locate("The accuracy improved across groups.")["claims"][0]["leads"] == []
    with pytest.raises(ValueError):
        locate("Table 2: Errors\n" * 501)


def test_cli_reading(tmp_path, monkeypatch):
    pdf = tmp_path / "doc.pdf"
    out = tmp_path / "review.json"
    pdf.write_bytes(b"%PDF-1.6")
    argv = ["locate", str(pdf), "--out", str(out), "--max-claims", "1"]
    assert main(argv) == 2

    def poppler(args, **kwargs):
        assert "-raw" in args and kwargs["input"] == pdf.read_bytes()
        return subprocess.CompletedProcess(
            args,
            0,
            b"We observed a decline. Accuracy improved by 8% in Table 2.\nTable 2: Accuracy",
        )

    monkeypatch.setattr(subprocess, "run", poppler)
    argv.append("--reading-order")
    assert main(argv) == 0 and main(argv) == 2
    doc = json.loads(out.read_bytes())
    assert doc["total_candidates"] == 2 and len(doc["claims"]) == 1
    assert doc["claims"][0]["references"] == ["Table 2"]
    assert doc["line_basis"] == "pdftotext -raw"


def read(path):
    with path.open(encoding="utf-8") as f:
        return list(csv.DictReader(f))


def test_fixed_budget_and_denominators():
    root = STUDY / "recovery"
    report = json.loads((root / "report.json").read_bytes())
    original = {r["id"]: r for r in read(STUDY / "results/localization.csv")}
    data = read(root / "queries.csv")
    volume = read(root / "volume.csv")
    assert {r["id"] for r in data} == set(original)
    assert len(data) == len(original) == 221
    assert {r["paper"] for r in data} == {r["paper"] for r in volume}
    assert len(volume) == 79
    assert all(int(r["budget"]) <= int(r["layout"]) for r in volume)
    for k, n in report["candidates"].items():
        assert sum(int(r[k]) for r in volume) == n
    for row in data:
        base = original[row["id"]]
        assert (base["paper"], base["target"], base["top1"]) == (
            row["paper"],
            row["target"],
            row["layout"],
        )
        leads = row["leads"].split("/") if row["leads"] else []
        assert int(row["returned"]) == len(leads) <= 3
        assert int(row["budget_hit"]) == (row["target"] == row["budget_first"])
        for k in (1, 3):
            assert int(row[f"top{k}"]) == (row["target"] in leads[:k])
    for key in ("top1", "top3", "budget"):
        hits = sum(int(r["budget_hit" if key == "budget" else key]) for r in data)
        returned = sum(
            bool(r["budget_first"]) if key == "budget" else min(int(key[-1]), int(r["returned"]))
            for r in data
        )
        assert report[key]["hits"] == hits
        assert report[key]["precision"] == round(hits / returned, 5)
        assert report[key]["recall"] == round(hits / 221, 5)
    abstracts = read(root / "abstracts.csv")
    for x, y in zip(abstracts, read(STUDY / "results/sentences.csv"), strict=True):
        assert all(x[k] == y[k] for k in ("paper", "sentence", "gold"))
    hits = sum(int(x["gold"]) * int(x["reading"]) for x in abstracts)
    assert report["sentences"]["hits"] == hits


def test_external_decisions_and_blind_alignment(monkeypatch, tmp_path):
    monkeypatch.syspath_prepend(str(STUDY))
    import blind
    import prospective

    # Synthetic requests use only the response schema. No model is invoked.
    panel = {f"{i}-{k}-{j}": ({}, i, k, j) for i in range(32) for k in "AB" for j in range(3)}
    answers = [dict(id=t, response="A") for t in reversed(panel)]
    result = blind.score(panel, answers)["full"]
    assert result["table_label_sensitive"] == 64 and result["both_mappings_correct"] == 0
    answers[0]["response"] = "unavailable"
    assert blind.score(panel, answers)["full"]["invalid"] == 1
    for bad in (answers[:-1], answers + [answers[0]]):
        with pytest.raises(ValueError):
            blind.score(panel, bad)
    for model, expected in json.loads((STUDY / "results/scores.json").read_bytes()).items():
        result = blind.replay(panel, STUDY / "results" / (model + ".jsonl"))
        for subset, m in expected.items():
            assert result[subset]["both_mappings_correct"] == m["both_mappings_correct"]
            assert result[subset]["table_label_sensitive"] == m["table_label_sensitive"]
            for letter in "AB":
                assert result[subset]["correct_pairs"][letter] == m[letter]["correct_pairs"]
                assert result[subset]["correct_tables"][letter] == m[letter]["correct_tables"]
    content = b"%PDF-1.6"
    sha = prospective.digest(content)
    path = tmp_path / (sha + ".pdf")
    path.write_bytes(content)
    text = "We found a gain in Table 2."
    doc = [dict(source="private", pdf_sha256=sha, sentences=[text, "Study background."])]
    manifest = prospective.batch(doc, [])
    monkeypatch.setattr(
        prospective.reading,
        "extract",
        lambda p: dict(sha256=sha, **locate(text + "\nTable 2: Accuracy")),
    )
    run = prospective.predict(doc, manifest, tmp_path)
    assert run["rows"][0]["links"] == ["Table 2"] and not run["rows"][1]["claim"]
    path.write_bytes(b"changed")
    with pytest.raises(ValueError):
        prospective.predict(doc, manifest, tmp_path)


def test_archive_statistics(monkeypatch):
    from collections import Counter
    from decimal import Decimal
    from math import isclose

    root = STUDY.parent / "uncertainty"
    monkeypatch.syspath_prepend(str(root))
    import crosscheck
    import replay

    trials = [7500, 7040, 7500]
    value = 72.28202652129151
    label, sem = replay.classify(trials, value)
    assert label == "population_over_n" and isclose(sem, 460 / 3)
    row = dict(n="3", archived=str(value), sample_sem=str(sem))
    assert crosscheck.check(list(map(Decimal, trials)), Decimal(str(value)), row) == label
    assert replay.classify(trials, sem)[0] == "sample_sem"
    assert replay.classify([3], 0)[0] == "singleton"
    assert replay.classify([3, 3], 0)[0] == "constant"
    assert replay.classify([], None)[0] == "missing_or_invalid"
    assert replay.classify([1, 2], -1)[0] == "unmatched"
    a = read(root / "results/archives.csv")
    f = read(root / "results/fields.csv")
    ids = {(x["paper"], x["run"]): x["sha256"] for x in a}
    assert len(ids) == len(a) == 59 and len(set(ids.values())) == 54
    assert sum(int(x["fields"]) for x in a) == len(f) == 670
    assert Counter(r["formula"] for r in f) == dict(
        population_over_n=345,
        population_over_root_n=76,
        constant=124,
        singleton=96,
        missing_or_invalid=29,
    )
    over = [r for r in f if r["formula"] == "population_over_n"]
    assert len({(ids[r["paper"], r["run"]], r["task"], r["field"]) for r in over}) == 302
    assert sum(r["run"] != "run_0" for r in over) == 285


def test_triage_requires_explicit_budget(tmp_path, monkeypatch):
    from vsa import reading, triage

    path = tmp_path / "out.json"
    args = ["locate", "example.pdf", "--out", str(path), "--triage"]
    assert main(args) == 2
    assert main([*args, "--reading-order"]) == 2
    assert main([*args, "--max-claims", "1"]) == 2
    doc = locate("We observed a decline. Accuracy improved by 8% in Table 2.\nTable 2: Accuracy")
    monkeypatch.setattr(reading, "extract", lambda _: doc)
    assert main([*args, "--reading-order", "--max-claims", "1"]) == 0
    output = json.loads(path.read_bytes())
    assert output["ranking"] == "vsa.triage.v1" and output["status"] == "unreviewed"
    assert output["total_candidates"] == 2
    assert len(output["claims"]) == 1
    assert all("review_score" not in c for c in doc["claims"])
    tied = triage.rank(doc, 2, [0] * len(triage.NAMES))
    assert [r["text"] for r in tied["claims"]] == [c["text"] for c in doc["claims"]]
    with pytest.raises(ValueError):
        triage.rank(doc, 1, [1])


def test_triage_held_out_counts():
    import hashlib

    from vsa import triage

    root = STUDY / "triage"
    rows = read(root / "triage.csv")
    report = json.loads((root / "triage.json").read_bytes())
    assert tuple(report["features"]) == triage.NAMES
    assert tuple(report["full_fit"]) == triage.WEIGHTS
    assert len(report["coefficients"]) == 5
    assert all(len(w) == len(triage.NAMES) for w in report["coefficients"])
    original = {r["id"]: r for r in read(STUDY / "recovery/queries.csv")}
    assert len(rows) == len({r["id"] for r in rows}) == len(original) == 221
    assert len({r["paper"] for r in rows}) == 79
    for r in rows:
        digest = hashlib.sha256(("triage-v1:" + r["paper"]).encode()).hexdigest()
        assert int(r["fold"]) == int(digest, 16) % 5
        prior = original[r["id"]]
        assert (r["paper"], r["target"], r["prior"]) == (
            prior["paper"],
            prior["target"],
            prior["budget_first"],
        )
        for key in ("new", "prior"):
            assert int(r[key + "_hit"]) == (r[key] == r["target"])
    assert report["new"]["hits"] == sum(int(r["new_hit"]) for r in rows) == 81
    assert report["new"]["returned"] == sum(bool(r["new"]) for r in rows) == 105
    assert report["paired"]["gained"] == sum(r["new_hit"] > r["prior_hit"] for r in rows) == 18
    assert report["paired"]["lost"] == sum(r["new_hit"] < r["prior_hit"] for r in rows) == 2
