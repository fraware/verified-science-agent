"""Regression tests for source state, replay limits and independent controls."""

import json
from pathlib import Path

import pytest

from vsa.benchmark import runner
from vsa.cli import main
from vsa.pipeline.build import build_report
from vsa.provenance.source_record import ensure_source_records

ROOT = Path(__file__).resolve().parents[1]
DEV = ROOT / "benchmarks/fixtures/dev"


def evidence(name):
    return json.loads((DEV / f"{name}_1_evidence.json").read_text())


@pytest.mark.parametrize(
    ("name", "state", "warning"),
    [
        ("source_substitution", "substituted", "SOURCE_SUBSTITUTION"),
        ("unavailable_source", "unavailable", "UNAVAILABLE_SOURCE"),
        ("temporal_cutoff", "cached", "TEMPORAL_CUTOFF"),
    ],
)
def test_degraded_source(name, state, warning):
    rows = evidence(name)
    rows[0]["summary"] = "A measured result that should never be asserted."
    report = build_report(
        {"question": "review this record"}, offline_evidence=rows, claim_mode="rule"
    )
    assert report["source_records"][0]["source_availability"] == state
    assert report["human_review"]["required"]
    assert report["validation_results"]["status"] != "fail"
    assert warning in " ".join(report["retrieval_warnings"])
    assert all("measured result" not in c["claim_text"] for c in report["claims"])
    if state == "unavailable":
        assert report["retrieval_status"] == "failed"


def test_restricted_manual_support_and_distinct_records(tmp_path):
    a, b = evidence("unavailable_source")[0], evidence("source_substitution")[0]
    b["evidence_id"] = "E002"
    assert a["raw_record_hash"] == b["raw_record_hash"]
    _, records = ensure_source_records([a, b])
    assert len(records) == 2
    src = tmp_path / "input.json"
    src.write_text(
        json.dumps(dict(question="review", evidence=[a], claims=[dict(evidence_ids=["E001"])]))
    )
    target = tmp_path / "report.json"
    assert main(["build", str(src), "--out", str(target)]) == 2
    assert not target.exists()


def test_explicit_checks_gate_success(monkeypatch):
    tasks = json.loads((ROOT / "benchmarks/tasks.json").read_text())["tasks"]
    task = next(row for row in tasks if row["task_id"] == "source_substitution_1")
    monkeypatch.setattr(runner, "_audit_stability", lambda report: 0.0)
    for patch in (
        {"check_audit_stable": True},
        {"expect_contradictions": True},
        {"expect_predicted_structure_label": True},
    ):
        assert not runner.score_task({**task, **patch}, fixtures_dir=DEV)["passed"]


def test_replay_budget(tmp_path, monkeypatch):
    src = ROOT / "examples/study/papers.json"
    monkeypatch.setattr("vsa.support.MAX_BYTES", src.stat().st_size + 1)
    target = tmp_path / "audit.json"
    assert main(["support", str(src), "--out", str(target)]) == 2
    assert not target.exists()


def test_mixed_eligibility_and_cutoff_date():
    unavailable = evidence("unavailable_source")[0]
    valid = evidence("temporal_cutoff")[0]
    valid["domain_metadata"] = {"temporal_cutoff": "2026-01-01T00:00:00Z"}
    valid["evidence_id"] = "E002"
    report = build_report(
        {"question": "review this record"}, offline_evidence=[unavailable, valid], claim_mode="rule"
    )
    assert report["retrieval_status"] == "partial"
    assert not any("TEMPORAL_CUTOFF" in warning for warning in report["retrieval_warnings"])
    assert report["claims"][0]["evidence_ids"] == ["E002"]


def test_response_type():
    from vsa.llm.providers import _response_object

    assert _response_object('{"claims":[]}') == {"claims": []}
    with pytest.raises(ValueError, match="JSON object"):
        _response_object("[]")


def test_sensitivity_ledger():
    checks = json.loads((ROOT / "examples/study/sensitivity.json").read_text())
    assert sum(row["test"] for row in checks["folds"]) == 1224
    for key in ["changed", "agreement_with_original_gold"]:
        assert len(checks[key]) == checks["draws"] == 100
        assert all(0 <= n <= 1224 for n in checks[key])
