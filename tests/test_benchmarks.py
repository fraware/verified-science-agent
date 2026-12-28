"""Benchmark tests."""

from __future__ import annotations

from pathlib import Path

from vsa.benchmark.runner import REQUIRED_CATEGORY_MINIMUMS, run_benchmark


def test_benchmark_offline_holdout():
    summary = run_benchmark(
        Path(__file__).resolve().parents[1] / "benchmarks" / "tasks.json",
        suite="holdout",
    )
    assert summary["suite"] == "holdout"
    assert summary["total"] >= 66
    assert summary["passed"] == summary["total"], {
        "failed": [r["task_id"] for r in summary["results"] if not r["passed"]],
        "governance_errors": summary.get("governance_errors"),
        "category_gaps": summary.get("category_gaps"),
    }
    assert not summary["regression"]
    for category, missing in summary["category_gaps"].items():
        assert missing == 0, f"missing {category} tasks: need {missing} more (minima={REQUIRED_CATEGORY_MINIMUMS})"


def test_required_gold_constraints_are_mandatory():
    """An otherwise passing task must fail each unsatisfied gold constraint."""
    import json

    from vsa.benchmark.runner import score_task

    root = Path(__file__).resolve().parents[1] / "benchmarks"
    tasks = json.loads((root / "tasks.json").read_text(encoding="utf-8"))["tasks"]
    task = next(item for item in tasks if item["task_id"] == "paper_doi")
    fixtures = root / "fixtures" / "dev"
    assert score_task(task, fixtures_dir=fixtures)["passed"]
    for constraint in (
        {"required_claim_ids": ["C001", "C999999"]},
        {"min_evidence": 999999},
        {"min_claims": 999999},
    ):
        changed = {**task, "gold_labels": {**task["gold_labels"], **constraint}}
        result = score_task(changed, fixtures_dir=fixtures)
        assert result["scores"]["overall"] >= 0.7
        assert result["scores"]["gold_label_score"] < 1
        assert not result["passed"], constraint


def test_review_coverage_is_explicit():
    import json

    from vsa.benchmark.runner import score_task

    root = Path(__file__).resolve().parents[1] / "benchmarks"
    tasks = json.loads((root / "tasks.json").read_text(encoding="utf-8"))["tasks"]
    task = next(item for item in tasks if item["task_id"] == "source_substitution_1")
    result = score_task(task, fixtures_dir=root / "fixtures" / "dev")
    assert result["optional_checks_requested"] == []
    assert result["missing_review_flags"] == []
    broken = {**task, "required_review_flags": ["safe_summary", "requires_clinical_review"]}
    result = score_task(broken, fixtures_dir=root / "fixtures" / "dev")
    assert result["missing_review_flags"] == ["requires_clinical_review"]
    assert not result["passed"]
