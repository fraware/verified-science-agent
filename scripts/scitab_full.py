"""Exploratory grouped cross-validation. Run with the versions in docs/full-study.md."""

import argparse
import csv
import hashlib
import json
import re
import subprocess
from pathlib import Path

import numpy as np
from scipy.sparse import hstack
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import confusion_matrix, f1_score
from sklearn.model_selection import GroupKFold
from threadpoolctl import threadpool_limits

REV = "217cfbd71ebf39ba26a0938f0d87a9fce560e0fe"
SHA = "883843572567e6e2457870c349be83dfc2392fe4d13d89317d06ccf908d21573"
LABELS = ["supports", "refutes", "not enough info"]


def groups(data):
    """Union papers sharing normalized text, table IDs or identical cell grids."""
    parent = {}

    def root(k):
        parent.setdefault(k, k)
        while parent[k] != k:
            k = parent[k]
        return k

    seen = {}
    for x in data:
        p = x["paper_id"]
        for key in (
            ("claim", " ".join(x["claim"].casefold().split())),
            ("id", x["table_id"]),
            ("grid", json.dumps(x["table_content_values"])),
        ):
            parent[root(p)] = root(seen.setdefault(key, p))
    return np.array([root(x["paper_id"]) for x in data])


def features(claim, table):
    words = set(re.findall(r"[a-z]+", claim.lower()))
    nums = set(re.findall(r"(?<!\w)[+-]?\d+(?:\.\d+)?", claim))
    cells = set(re.findall(r"(?<!\w)[+-]?\d+(?:\.\d+)?", table))
    return [
        len(words & set(re.findall(r"[a-z]+", table.lower()))) / max(len(words), 1),
        len(nums & cells) / max(len(nums), 1),
        int(bool(nums - cells)),
        int(bool(nums) and nums <= cells),
    ]


def study(data, out):
    labels = np.array([LABELS.index(x["label"]) for x in data])
    claims = np.array([x["claim"] for x in data])
    tables = [
        " ".join(x["table_column_names"] + [v for row in x["table_content_values"] for v in row])
        for x in data
    ]
    g = groups(data)
    fold = np.full(len(data), -1)
    preds = {k: np.full(len(data), -1) for k in ("majority", "claim", "paired", "swapped")}

    def bindings(ix, other):
        return np.array([features(claims[i], tables[j]) for i, j in zip(ix, other, strict=True)])

    for k, (train, test) in enumerate(GroupKFold(5).split(claims, groups=g)):
        fold[test] = k
        preds["majority"][test] = np.bincount(labels[train]).argmax()
        vec = TfidfVectorizer(ngram_range=(1, 2), min_df=2)
        a, b = vec.fit_transform(claims[train]), vec.transform(claims[test])
        preds["claim"][test] = LogisticRegression(max_iter=1000).fit(a, labels[train]).predict(b)
        model = LogisticRegression(max_iter=1000).fit(
            hstack([a, bindings(train, train)]), labels[train]
        )
        other = [next(j for j in np.roll(test, -i - 1) if g[j] != g[t]) for i, t in enumerate(test)]
        for name, ids in [("paired", test), ("swapped", other)]:
            preds[name][test] = model.predict(hstack([b, bindings(test, ids)]))
    if (fold < 0).any() or any((p < 0).any() for p in preds.values()):
        raise RuntimeError("Missing out-of-fold predictions")
    scores = {}
    for name, p in preds.items():
        scores[name] = dict(
            correct=int((labels == p).sum()),
            macro_f1=round(f1_score(labels, p, average="macro"), 5),
            confusion=confusion_matrix(labels, p, labels=[0, 1, 2]).tolist(),
        )
    rng = np.random.default_rng(42)
    masks = np.array([g == v for v in np.unique(g)], dtype=int)
    draws = rng.integers(len(masks), size=(10000, len(masks)))
    intervals = {}
    for name in ("claim", "swapped"):
        delta = (labels == preds["paired"]).astype(int) - (labels == preds[name])
        diff = (masks @ delta)[draws].sum(1) / masks.sum(1)[draws].sum(1)
        intervals[name] = np.quantile(diff, [0.025, 0.975]).round(5).tolist()
    with (out / "predictions.csv").open("w", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["id", "paper", "group", "fold", "gold", *preds])
        for i, x in enumerate(data):
            writer.writerow(
                [x["id"], x["paper_id"], g[i], fold[i], labels[i], *[p[i] for p in preds.values()]]
            )
    return dict(
        revision=REV,
        sha256=SHA,
        n=len(data),
        groups=len(masks),
        labels=LABELS,
        scores=scores,
        changed_on_swap=int((preds["paired"] != preds["swapped"]).sum()),
        paired_minus_control_95=intervals,
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("repo", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    raw = subprocess.check_output(
        ["git", "-C", str(args.repo), "show", REV + ":dataset/sci_tab.json"]
    )
    if hashlib.sha256(raw).hexdigest() != SHA:
        raise SystemExit("Unexpected dataset")
    args.out.mkdir(exist_ok=True, parents=True)
    with threadpool_limits(limits=1):
        report = study(json.loads(raw), args.out)
    (args.out / "scores.json").write_text(json.dumps(report, indent=2) + "\n")
