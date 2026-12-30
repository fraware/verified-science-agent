"""Reproduce the contextual policy using the pinned out-of-fold sentence scores."""

import argparse
import json
from itertools import groupby
from pathlib import Path

from evaluate import ledger, match, metrics
from prepare import SEEN, fetch, reserve
from triage_eval import BASE, fold, read
from uncertainty import paired_interval

from vsa import reading, triage
from vsa.alignment import align


def first(doc, claim):
    c = match(claim, doc["claims"])
    if not c:
        return "", "unmatched"
    name = doc["regions"][c["leads"][0]["region"]]["name"] if c["leads"] else ""
    return name, c.get("alignment", "original")


def summarize(rows, volume):
    report = dict(
        reviewed=volume,
        papers=len({r["paper"] for r in rows}),
        paired=paired_interval(rows, "hit", "old_hit"),
    )
    for name, key in (("original", "prior"), ("contextual", "selected")):
        report[name] = metrics(
            sum(r[key] == r["target"] for r in rows), sum(bool(r[key]) for r in rows), len(rows)
        )
    return report


def evaluate(data, out):
    labels = {r["claim_id"]: r for r in fetch(data, "dev_task1_release.json")}
    folds = json.loads((BASE / "triage/triage.json").read_bytes())["coefficients"]
    budget = {r["paper"]: int(r["budget"]) for r in read("recovery/volume.csv")}
    original = {r["id"]: r for r in read("results/localization.csv")}
    rows = []
    volume = 0
    seen = set()
    for paper, group in groupby(read("triage/triage.csv"), key=lambda r: r["paper"]):
        if reserve(paper) or paper in SEEN or paper in seen or paper not in budget:
            raise ValueError("Unexpected paper")
        seen.add(paper)
        doc = reading.extract(data / "pdf" / (paper + ".pdf"))
        old = triage.rank(doc, budget[paper], folds[fold(paper)])
        new = align(doc, old)
        if len(new["claims"]) != budget[paper]:
            raise ValueError("Review volume changed")
        volume += len(new["claims"])
        for r in group:
            key = r["id"]
            src = original[key]
            if (
                doc["sha256"] != src["sha256"]
                or src["paper"] != paper
                or src["target"] != r["target"]
                or labels[key]["paper_id"] != paper
                or labels[key]["label"] != "Supported"
                or int(r["fold"]) != fold(paper)
            ):
                raise ValueError(key)
            text = labels[key]["claim"]
            prior, _ = first(old, text)
            if prior != r["new"]:
                raise ValueError("Triage drift")
            selected, reason = first(new, text)
            rows.append(
                dict(
                    id=key,
                    paper=paper,
                    target=r["target"],
                    prior=prior,
                    selected=selected,
                    reason=reason,
                    old_hit=int(prior == r["target"]),
                    hit=int(selected == r["target"]),
                )
            )
    if seen != budget.keys() or len(rows) != 221 or {r["id"] for r in rows} != original.keys():
        raise ValueError("Incomplete evaluation")
    out.mkdir(exist_ok=True, parents=True)
    ledger(out / "queries.csv", rows)
    summary = summarize(rows, volume)
    (out / "report.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    print(summary)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("data", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    evaluate(args.data, args.out)
