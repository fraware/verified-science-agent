"""Resample complete papers, preserving within-paper and cross-method dependence."""

import csv
import json
import random
from collections import defaultdict
from pathlib import Path


def paired_interval(rows, raw, original):
    """Percentile interval on the paired change in micro recall."""
    clusters = defaultdict(list)
    for r in rows:
        clusters[r["paper"]].append(int(r[raw]) - int(r[original]))
    values = [(sum(v), len(v)) for _, v in sorted(clusters.items())]
    rng = random.Random(42)
    deltas = []
    for _ in range(10000):
        hits, total = zip(*rng.choices(values, k=len(values)), strict=True)
        deltas.append(sum(hits) / sum(total))
    deltas.sort()
    return dict(
        papers=len(values),
        gained=sum(int(r[raw]) > int(r[original]) for r in rows),
        lost=sum(int(r[raw]) < int(r[original]) for r in rows),
        delta=round(sum(x for x, _ in values) / len(rows), 5),
        interval=[round(deltas[i], 5) for i in [249, 9749]],
    )


if __name__ == "__main__":
    import sys

    out = Path(sys.argv[1])
    with (out / "diagnostics.csv").open() as f:
        rows = list(csv.DictReader(f))
    results = {
        k: paired_interval(rows, "raw_" + k, "layout_" + k) for k in ("exact", "matched", "hit")
    }
    (out / "paired.json").write_text(json.dumps(results, indent=2) + "\n")
