"""Require a second offline run with identical task outputs and record file digests."""

import hashlib
import json
import subprocess
from pathlib import Path


def index(summary):
    rows = {r["task_id"]: r for r in summary["results"]}
    if (
        summary["mode"] != "offline"
        or summary["suite"] != "holdout"
        or len(rows) != summary["total"]
        or len(rows) != len(summary["results"])
        or len(rows) < 66
        or any(r["passed"] is not True for r in rows.values())
    ):
        raise ValueError("Expected a complete passing offline holdout with unique task IDs")
    return rows


def main():
    directory = Path("reports")
    baseline = json.loads((directory / "acceptance_baseline.json").read_bytes())
    if baseline["network_allowed"] or any(baseline["command_exit_codes"].values()):
        raise ValueError("Expected successful offline acceptance first")
    first = directory / "benchmark_summary.json"
    second = directory / "benchmark_repeat.json"
    subprocess.run(["vsa", "benchmark", "--out", str(second)], check=True)
    a, b = (index(json.loads(p.read_bytes())) for p in (first, second))
    changed = sorted(k for k in a.keys() | b.keys() if a.get(k) != b.get(k))
    paths = [
        first,
        second,
        directory / "acceptance_baseline.json",
        directory / "brca1_report.json",
        directory / "brca1_report.md",
        directory / "audit.json",
    ]
    manifest = {
        "commit": baseline["git_sha"],
        "tasks": len(a),
        "changed_task_ids": changed,
        "sha256": {p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in paths},
    }
    (directory / "replay_manifest.json").write_text(
        json.dumps(manifest, indent=2) + "\n", encoding="utf-8"
    )
    if changed:
        raise ValueError(f"Task outcomes changed on replay: {changed}")
    print(f"Identical task records on both runs: {len(a)}")


if __name__ == "__main__":
    main()
