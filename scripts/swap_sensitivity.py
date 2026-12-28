"""Sensitivity to donor choice, preserving the original folds and fitted predictions."""

import argparse
import csv
import hashlib
import json
import subprocess
from pathlib import Path

import numpy as np
from scipy.sparse import hstack
from scitab_full import LABELS, REV, SHA, features, groups
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from threadpoolctl import threadpool_limits

DRAWS = 100
SEED = 2317


def sensitivity(data, rows):
    """Sample held-out donor rows uniformly with replacement, excluding the recipient group."""
    if len(rows) != len(data) or len({r["id"] for r in rows}) != len(data):
        raise ValueError("Incomplete prediction ledger")
    g = groups(data)
    for x, r, group in zip(data, rows, g, strict=True):
        if (x["id"], x["paper_id"], group, x["label"]) != (
            r["id"],
            r["paper"],
            r["group"],
            LABELS[int(r["gold"])],
        ):
            raise ValueError("Prediction ledger disagrees with source")
    claims = np.array([x["claim"] for x in data])
    tables = [
        " ".join(x["table_column_names"] + [v for row in x["table_content_values"] for v in row])
        for x in data
    ]
    folds = np.array([int(r["fold"]) for r in rows])
    labels = np.array([int(r["gold"]) for r in rows])
    original = np.array([int(r["paired"]) for r in rows])
    rng = np.random.default_rng(SEED)
    changed = np.zeros(DRAWS, dtype=int)
    correct = np.zeros(DRAWS, dtype=int)
    sizes = []
    for f in np.unique(folds):
        train, test = np.flatnonzero(folds != f), np.flatnonzero(folds == f)
        if set(g[train]) & set(g[test]):
            raise ValueError("Group leakage")
        sizes.append(
            dict(
                fold=int(f),
                test=len(test),
                largest_group=int(np.unique(g[test], return_counts=True)[1].max()),
            )
        )
        vec = TfidfVectorizer(ngram_range=(1, 2), min_df=2)
        a, b = vec.fit_transform(claims[train]), vec.transform(claims[test])
        paired = np.array([features(c, t) for c, t in zip(claims, tables, strict=True)])
        model = LogisticRegression(max_iter=1000).fit(hstack([a, paired[train]]), labels[train])
        if not np.array_equal(model.predict(hstack([b, paired[test]])), original[test]):
            raise ValueError("Failed to reproduce original paired predictions")
        draws = np.empty((DRAWS, len(test), 4))
        for col, i in enumerate(test):
            pool = test[g[test] != g[i]]
            donors = rng.choice(pool, size=DRAWS)
            cache = {t: features(claims[i], t) for t in {tables[j] for j in donors}}
            draws[:, col, :] = [cache[tables[j]] for j in donors]
        for k, bindings in enumerate(draws):
            p = model.predict(hstack([b, bindings]))
            changed[k] += np.sum(p != original[test])
            correct[k] += np.sum(p == labels[test])
    return dict(
        seed=SEED,
        draws=DRAWS,
        folds=sizes,
        changed=changed.tolist(),
        agreement_with_original_gold=correct.tolist(),
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("repo", type=Path)
    args = parser.parse_args()
    raw = subprocess.check_output(
        ["git", "-C", str(args.repo), "show", REV + ":dataset/sci_tab.json"]
    )
    if hashlib.sha256(raw).hexdigest() != SHA:
        raise SystemExit("Unexpected dataset")
    ledger = Path(__file__).resolve().parents[1] / "examples/study/predictions.csv"
    with ledger.open(newline="") as stream, threadpool_limits(limits=1):
        print(json.dumps(sensitivity(json.loads(raw), list(csv.DictReader(stream))), indent=2))
