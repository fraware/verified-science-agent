"""Audit regression fixture overlap and missing-claim sensitivity offline."""

import json
from collections import Counter
from copy import deepcopy
from pathlib import Path

from vsa.benchmark.governance import validate_tasks_document
from vsa.benchmark.runner import run_benchmark, score_task


def main():
    root = Path("benchmarks")
    doc = json.loads((root / "tasks.json").read_text(encoding="utf-8"))
    dev, holdout = (root / "fixtures" / name for name in ("dev", "holdout"))
    for directory in (dev, holdout):
        if not directory.is_dir():
            raise FileNotFoundError(directory)
    paths = [p for p in holdout.rglob("*") if p.is_file()]
    matches = [
        p.relative_to(holdout).as_posix()
        for p in paths
        if (dev / p.relative_to(holdout)).is_file()
        and p.read_bytes() == (dev / p.relative_to(holdout)).read_bytes()
    ]
    baseline = run_benchmark(suite="holdout")
    comparison = run_benchmark(suite="dev")
    if baseline["governance_errors"] or comparison["governance_errors"]:
        raise ValueError("Invalid benchmark document")
    candidates = []
    partial = []
    for task, result in zip(doc["tasks"], baseline["results"], strict=True):
        if result["task_id"] != task["task_id"]:
            raise ValueError("Inconsistent task order")
        if not task.get("expect_pass", True) or not result["passed"]:
            continue
        if result["scores"]["review_boundary_accuracy"] < 1:
            partial.append(task["task_id"])
        variant = deepcopy(task)
        variant.setdefault("gold_labels", {})["required_claim_ids"] = ["C999999"]
        candidates.append(variant)
    modified = {**doc, "tasks": candidates}
    errors = validate_tasks_document(modified)
    if errors:
        raise ValueError(errors)
    trials = []
    for candidate in candidates:
        result = score_task(candidate, fixtures_dir=holdout, offline=True)
        if result["scores"]["gold_label_score"] != 0:
            raise ValueError(f"Control did not fail gold scoring for {result['task_id']}")
        trials.append(
            {
                "task": result["task_id"],
                "passed": result["passed"],
                "overall": result["scores"]["overall"],
            }
        )
    print(
        json.dumps(
            {
                "tasks": baseline["total"],
                "questions": len({t["input_question"] for t in doc["tasks"]}),
                "holdout_files": len(paths),
                "matching_dev_files": sorted(matches),
                "passed": {"dev": comparison["passed"], "holdout": baseline["passed"]},
                "identical_task_results": comparison["results"] == baseline["results"],
                "validation_statuses": Counter(t["validation_status"] for t in baseline["results"]),
                "incomplete_required_review_coverage": partial,
                "missing_claim_control": {
                    "tested": len(trials),
                    "still_passed": sum(t["passed"] for t in trials),
                    "results": trials,
                },
            },
            indent=2,
        )
    )


if __name__ == "__main__":
    main()
