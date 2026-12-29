"""Reconstruct observed failure stages from public development ledgers, with no relabeling."""

import argparse
import csv
import hashlib
import json
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent


def read(path, keys):
    with (ROOT / path).open(encoding="utf-8") as f:
        rows = list(csv.DictReader(f))
    keyed = {tuple(r[k] for k in keys): r for r in rows}
    if len(keyed) != len(rows):
        raise ValueError(f"Duplicate key in {path}")
    return keyed


def analyze():
    query = read("recovery/queries.csv", ["id", "paper"])
    diagnostic = read("results/diagnostics.csv", ["id", "paper"])
    sentences = read("recovery/abstracts.csv", ["paper", "sentence"])
    old = read("results/sentences.csv", ["paper", "sentence"])
    if query.keys() != diagnostic.keys() or sentences.keys() != old.keys():
        raise ValueError("Unpaired source records")
    details = []
    for key, r in query.items():
        d = diagnostic[key]
        first, three, matched, budget = (
            int(r[k]) for k in ("top1", "top3", "matched", "budget_hit")
        )
        if not (budget <= first <= three <= matched) or not r["target"]:
            raise ValueError(key)
        if not matched:
            reason = "unmatched_raw_present" if d["raw_exact"] == "1" else "unmatched_raw_absent"
        elif not three:
            reason = "target_outside_top_three"
        elif not first:
            reason = "target_second_or_third"
        elif not budget:
            reason = "correct_first_lost_at_budget"
        else:
            reason = "correct_first_retained"
        details.append(
            dict(
                stage=reason,
                **r,
                raw_exact=d["raw_exact"],
                layout_exact=d["layout_exact"],
                isolated=d["isolated"],
            )
        )
    errors = []
    for k, r in sentences.items():
        if old[k]["gold"] != r["gold"]:
            raise ValueError(k)
        if r["gold"] != r["reading"]:
            errors.append(
                dict(
                    stage="false_positive" if r["reading"] == "1" else "false_negative",
                    previous=old[k]["vsa"],
                    **r,
                )
            )

    def summarize(rows):
        return {
            stage: dict(count=n, papers=len({r["paper"] for r in rows if r["stage"] == stage}))
            for stage, n in sorted(Counter(r["stage"] for r in rows).items())
        }

    return (
        dict(
            queries=summarize(details),
            sentence_errors=summarize(errors),
            records_sha256=hashlib.sha256(
                json.dumps([details, errors], sort_keys=True).encode()
            ).hexdigest(),
        ),
        details,
        errors,
    )


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("out", type=Path)
    folder = cli.parse_args().out
    folder.mkdir(parents=True, exist_ok=True)
    summary, queries, errors = analyze()
    (folder / "summary.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    for name, rows in [("queries", queries), ("sentence_errors", errors)]:
        with (folder / f"{name}.csv").open("w", encoding="utf-8", newline="") as f:
            writer = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator="\n")
            writer.writeheader()
            writer.writerows(rows)
