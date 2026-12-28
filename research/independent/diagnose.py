"""Exploratory diagnostics. Keep frozen extraction and retrieval ledgers unchanged."""

import argparse
import csv
import json
import re
import subprocess
from pathlib import Path

from evaluate import TEST_SHA, ledger, match, metrics, normalize
from prepare import digest, fetch

from vsa.locate import locate

TRAIN_SHA = "ab3530026ebaee35ab9af0271c36dc6675ac15ddfacccb36e4dcc8d66d6d6af2"


def read_abstracts(path, expected):
    raw = path.read_bytes()
    if digest(raw) != expected:
        raise ValueError(f"Unexpected data in {path}")
    return [json.loads(line) for line in raw.splitlines()]


def classifier(dataset, out):
    """Fit once on the upstream training split after removing exact sentence overlaps."""
    from sklearn.feature_extraction.text import TfidfVectorizer
    from sklearn.linear_model import LogisticRegression
    from sklearn.pipeline import make_pipeline

    train = read_abstracts(dataset / "train_labels.json", TRAIN_SHA)
    test = read_abstracts(dataset / "test_labels.json", TEST_SHA)
    if {r["paper_id"] for r in train} & {r["paper_id"] for r in test}:
        raise ValueError("Shared paper")
    excluded = {s.casefold().strip() for r in test for s in r["sentences"]}
    pairs = [(s, int(y)) for r in train for s, y in zip(r["sentences"], r["labels"], strict=True)]
    clean = [(s, y) for s, y in pairs if s.casefold().strip() not in excluded]
    x, y = zip(*clean, strict=True)
    model = make_pipeline(
        TfidfVectorizer(ngram_range=(1, 2), min_df=2),
        LogisticRegression(
            class_weight="balanced", max_iter=1000, solver="liblinear", random_state=42
        ),
    )
    model.fit(x, y)
    pred = iter(model.predict([s for r in test for s in r["sentences"]]))
    rows = [
        dict(paper=r["paper_id"], sentence=i, gold=int(label), prediction=int(next(pred)))
        for r in test
        for i, label in enumerate(r["labels"])
    ]
    ledger(out / "linear.csv", rows)
    return dict(
        training=len(clean),
        excluded=len(pairs) - len(clean),
        **metrics(
            sum(r["prediction"] * r["gold"] for r in rows),
            sum(r["prediction"] for r in rows),
            sum(r["gold"] for r in rows),
        ),
    )


def diagnostics(root, out):
    """Separate the effects of text layout, segmentation and explicit cross-references."""
    records = {s["claim_id"]: s for s in fetch(root, "dev_task1_release.json")}
    rows = []
    cache = {}
    with (out / "localization.csv").open() as stream:
        for record in csv.DictReader(stream):
            paper = record["paper"]
            claim = records[record["id"]]["claim"]
            if paper not in cache:
                pdf = (root / "pdf" / (paper + ".pdf")).read_bytes()
                if digest(pdf) != record["sha256"]:
                    raise ValueError(paper)
                cache[paper] = {}
                for mode in ("layout", "raw"):
                    text = subprocess.run(
                        ["pdftotext", "-" + mode, "-enc", "UTF-8", "-", "-"],
                        input=pdf,
                        capture_output=True,
                        check=True,
                        timeout=45,
                    ).stdout.decode()
                    cache[paper][mode] = (normalize(text), locate(text))
            row = dict(id=record["id"], paper=paper, isolated=int(bool(locate(claim)["claims"])))
            for mode, (text, doc) in cache[paper].items():
                row[mode + "_exact"] = int(normalize(claim) in text)
                candidate = match(claim, doc["claims"])
                row[mode + "_matched"] = int(bool(candidate))
                top = (
                    [doc["regions"][r["region"]]["name"] for r in candidate["leads"][:1]]
                    if candidate
                    else []
                )
                row[mode + "_hit"] = int(record["target"] in top)
            if (row["layout_matched"], row["layout_hit"]) != (
                int(record["detected"]),
                int(record["top1"]),
            ):
                raise ValueError("Layout results changed")
            citation = re.search(r"\b(Table|Figure)\s+(\d+)\b", claim, re.I)
            row["cited"] = int(bool(citation))
            row["cited_hit"] = int(
                bool(citation) and citation[1].title() + " " + citation[2] == record["target"]
            )
            rows.append(row)
    ledger(out / "diagnostics.csv", rows)
    return {k: sum(r[k] for r in rows) for k in rows[0] if k not in ("id", "paper")}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dataset", type=Path)
    parser.add_argument("data", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    report = dict(pdf=diagnostics(args.data, args.out), linear=classifier(args.dataset, args.out))
    (args.out / "diagnostics.json").write_text(json.dumps(report, indent=2) + "\n")
