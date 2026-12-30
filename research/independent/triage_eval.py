"""Paper-grouped development evaluation. No access to prospective documents."""

import argparse
import csv
import json
from collections import defaultdict
from pathlib import Path

from evaluate import ledger, match, metrics
from prepare import SEEN, digest, fetch, reserve
from uncertainty import paired_interval

from vsa import reading, triage

BASE = Path(__file__).parent


def read(name):
    with (BASE / name).open(encoding="utf-8") as f:
        return list(csv.DictReader(f))


def fold(paper):
    return int(digest(("triage-v1:" + paper).encode()), 16) % 5


def fit(records, held_out):
    from sklearn.linear_model import LogisticRegression

    training = [(x, y) for group, x, y in records if group != held_out]
    x, y = zip(*training, strict=True)
    model = LogisticRegression(C=1.0, solver="lbfgs", tol=1e-10, max_iter=500).fit(x, y)
    if model.n_iter_[0] >= 500:
        raise ValueError("Convergence failure")
    return [round(10000 * float(c)) for c in model.coef_[0]]


def evaluate(data, out):
    source = {r["claim_id"]: r for r in fetch(data, "dev_task1_release.json")}
    groups = defaultdict(list)
    for r in read("results/localization.csv"):
        groups[r["paper"]].append(r)
    budget = {r["paper"]: int(r["budget"]) for r in read("recovery/volume.csv")}
    old = {r["id"]: r for r in read("recovery/queries.csv")}
    records = []
    docs = {}
    if len(groups) != 79 or set(groups) != set(budget) or len(old) != 221:
        raise ValueError("Incomplete development ledger")
    hashes = set()
    for paper, queries in sorted(groups.items()):
        if reserve(paper) or paper in SEEN:
            raise ValueError("Excluded paper")
        doc = reading.extract(data / "pdf" / (paper + ".pdf"))
        if doc["sha256"] in hashes:
            raise ValueError("Repeated PDF across groups")
        hashes.add(doc["sha256"])
        docs[paper] = doc
        positive = set()
        for r in queries:
            item = source[r["id"]]
            if (
                doc["sha256"] != r["sha256"]
                or item["paper_id"] != paper
                or item["label"] != "Supported"
            ):
                raise ValueError("Unexpected paper or annotation")
            c = match(item["claim"], doc["claims"])
            if c and c["leads"] and doc["regions"][c["leads"][0]["region"]]["name"] == r["target"]:
                positive.add(id(c))
        records.extend(
            (fold(paper), triage.features(doc, c), int(id(c) in positive))
            for c in doc["claims"]
            if c["leads"]
        )
    if sum(len(d["claims"]) for d in docs.values()) != 11818:
        raise ValueError("Extraction drift")
    coefficients = [fit(records, k) for k in range(5)]
    rows = []
    for paper, doc in docs.items():
        limit = budget[paper]
        baseline = reading.shortlist(doc, limit)
        revised = triage.rank(doc, limit, coefficients[fold(paper)])
        if len(revised["claims"]) != limit:
            raise ValueError("Unmatched candidate count")
        for r in groups[paper]:

            def first(report, r=r, doc=doc):
                c = match(source[r["id"]]["claim"], report["claims"])
                return doc["regions"][c["leads"][0]["region"]]["name"] if c and c["leads"] else ""

            prior = first(baseline)
            if prior != old[r["id"]]["budget_first"]:
                raise ValueError("Baseline drift")
            new = first(revised)
            rows.append(
                dict(
                    id=r["id"],
                    paper=paper,
                    fold=fold(paper),
                    target=r["target"],
                    prior=prior,
                    new=new,
                    prior_hit=int(prior == r["target"]),
                    new_hit=int(new == r["target"]),
                )
            )
    if len(rows) != len(old) or {r["id"] for r in rows} != old.keys():
        raise ValueError("Query membership changed")
    summary = dict(
        candidates=sum(budget.values()),
        papers=len(docs),
        features=list(triage.NAMES),
        coefficients=coefficients,
        full_fit=fit(records, None),
        paired=paired_interval(rows, "new_hit", "prior_hit"),
    )
    for name in ("prior", "new"):
        summary[name] = metrics(
            sum(r[name + "_hit"] for r in rows), sum(bool(r[name]) for r in rows), len(rows)
        )
    out.mkdir(parents=True, exist_ok=True)
    ledger(out / "triage.csv", rows)
    (out / "triage.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    print(summary["paired"], summary["new"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("data", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    evaluate(args.data, args.out)
