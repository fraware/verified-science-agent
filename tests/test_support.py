"""Regression and negative controls for exact, scoped numerical support."""

import json
from pathlib import Path

import pytest

from vsa.cli import main
from vsa.support import evaluate, render_html

ROOT = Path(__file__).resolve().parents[1]


@pytest.fixture
def study():
    return json.loads((ROOT / "examples/support/papers.json").read_text(encoding="utf-8"))


def first(doc):
    return evaluate(doc)["results"][0]


def test_selected_papers(study):
    assert [r["status"] for r in evaluate(study)["results"]] == [
        "contradicted",
        "supported",
        "supported",
        "supported",
        "contradicted",
        "contradicted",
        "supported",
    ]


@pytest.mark.parametrize("key", ["scope", "unit", "metric", "candidate", "reference", "source"])
def test_nonbinding_citation(study, key):
    study["claims"][0][key] = "unknown"
    row = first(study)
    assert row["citation_present"] == (key != "source")
    assert row["status"] == "insufficient"


def test_exact_order_and_ties(study):
    v = study["evidence"][0]["values"]
    c = study["claims"][0]
    v[c["candidate"]] = "1.0000000000000000000000000000000000000001"
    v[c["reference"]] = "1.0000000000000000000000000000000000000002"
    assert first(study)["status"] == "supported"
    v[c["reference"]] = v[c["candidate"]]
    assert first(study)["status"] == "contradicted"
    c.update(operator="maximum", reference=None)
    assert len(first(study)["targets"]) == 2


@pytest.mark.parametrize("bad", [True, 1, None, "NaN", "1e90", "0.1\n", "9" * 41])
def test_bad_number(study, bad):
    study["evidence"][0]["values"]["Baseline"] = bad
    with pytest.raises(ValueError):
        evaluate(study)


def test_duplicate_ids(study):
    study["evidence"].append(study["evidence"][0])
    with pytest.raises(ValueError):
        evaluate(study)


def test_no_active_markup(study):
    value = "</script><img src=x>"
    study["evidence"][0]["locator"] = value
    assert value not in render_html(evaluate(study))
    study["evidence"][0]["url"] = "javascript:alert(1)"
    with pytest.raises(ValueError):
        evaluate(study)


def test_cli_replay(tmp_path, study):
    source, result, html = [tmp_path / p for p in ("in.json", "audit.json", "view.html")]
    source.write_text(json.dumps(study), encoding="utf-8")
    assert main(["support", str(source), "--out", str(result), "--html", str(html)]) == 0
    assert "__REPORT__" not in html.read_text(encoding="utf-8")
    assert main(["support", str(result), "--strict"]) == 1
    edited = json.loads(result.read_text(encoding="utf-8"))
    edited["results"][0]["status"] = "supported"
    result.write_text(json.dumps(edited), encoding="utf-8")
    assert main(["support", str(result)]) == 2
    source.write_text('{"schema":"one","schema":"two"}', encoding="utf-8")
    assert main(["support", str(source)]) == 2


def test_scientific_table_scope_control():
    from scripts.scitab_replay import translate

    rows = [["A", "-", "70/79", "75/82"], ["B", "-", "69/78", "76/83"]]
    assert translate(620, rows)[0] == "supports"
    rows[-1][-1] = "74/81"
    assert translate(620, rows)[0] == "refutes"
    assert translate(551, [])[0].startswith("abstain")
