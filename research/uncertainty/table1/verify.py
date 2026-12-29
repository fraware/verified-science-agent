"""Replay Table 1 from archived bytes with exact rational arithmetic. Python 3.10+."""

import argparse
import hashlib
import json
import math
import subprocess
from fractions import Fraction as F
from itertools import combinations, product
from pathlib import Path

HERE = Path(__file__).resolve().parent
REV = "22eb79b747d6df6cef821d495b5e99996c9771ee"
TASKS = ["circle", "dino", "line", "moons"]
LOW, HIGH = F("0.44085"), F("0.44095")
TOP = F("0.34735")
START = '<script type="application/json" id="archive">'
END = "</script>"


def check(ok, reason):
    if not ok:
        raise ValueError(reason)


def unique(pairs):
    data = dict(pairs)
    check(len(data) == len(pairs), "Duplicate JSON field")
    return data


def pinned(repo=None):
    """Check all six byte strings and optionally require equality to Git objects."""
    html = (HERE / "replay.html").read_text(encoding="utf-8")
    check(html.count(START) == 1, "Missing or repeated source block")
    body = html.split(START)[1].split(END)[0]
    archive = json.loads(body, object_pairs_hook=unique)
    files = archive["files"]
    check(len(files) == 6, "Expected six runs")
    hashes = [hashlib.sha256(text.encode()).hexdigest() for text in files]
    check(hashes == archive["hashes"], "Source digest mismatch")
    if repo is not None:
        originals = []
        for i, text in enumerate(files):
            path = f"example_papers/grid_based_noise_adaptation/run_{i}/final_info.json"
            blob = subprocess.check_output(["git", "-C", str(repo), "show", REV + ":" + path])
            check(text.encode() == blob, f"Run {i} differs from pinned archive")
            originals.append(blob.decode("utf-8"))
        rebuilt = json.dumps({"files": originals, "hashes": hashes}).replace("<", r"\u003c")
        check(body == rebuilt, "Embedded archive is not the canonical build")
    rows = []
    for text in files:
        row = json.loads(text, parse_float=str, object_pairs_hook=unique)
        check(sorted(row) == TASKS, "Task mismatch")
        rows.append([row[k]["means"]["kl_divergence"] for k in TASKS])
    return hashes, rows


def edges(x):
    """All singletons and two-point blends needed at the two rounding boundaries."""
    for i, a in enumerate(x):
        if LOW <= a <= HIGH:
            yield i, i, F(0)
    for i, j in combinations(range(len(x)), 2):
        for boundary in (LOW, HIGH):
            if min(x[i], x[j]) < boundary < max(x[i], x[j]):
                yield i, j, (boundary - x[i]) / (x[j] - x[i])


def extrema(y, blends):
    values = [y[i] + t * (y[j] - y[i]) for i, j, t in blends]
    return min(values), max(values)


def certify(rows):
    """Prove the lower bound and attain it. No reliance on browser optimization."""
    x = rows[0]
    # The supporting line touches circle at run 3 and dino at run 0.
    slope = (x[1] - rows[3][0]) / (x[1] - x[0])
    intercept = x[1] * (1 - slope)
    check(slope > 0, "Unexpected supporting slope")
    for row in rows:
        for a, b in zip(x, row, strict=True):
            check(b >= slope * a + intercept, "Point below supporting line")
            check(b >= F("1.08") * a - F(".085"), "Simple bound failed")
    t = (LOW - x[0]) / (x[1] - x[0])
    minimum = slope * LOW + intercept
    check(0 <= t <= 1 and (1 - t) * x[0] + t * x[1] == LOW, "Infeasible witness")
    check((1 - t) * rows[3][0] + t * x[1] == minimum > TOP, "No strict gap")
    # Cross-check independently by testing every assignment of runs to tasks.
    blends = list(edges(x))
    assignments = [extrema(y, blends)[0] for y in product(*zip(*rows, strict=True))]
    check(len(assignments) == 1296 and min(assignments) == minimum, "Enumeration mismatch")
    return dict(
        slope=str(slope),
        intercept=str(intercept),
        minimum=str(minimum),
        minimum_decimal=float(minimum),
        dino_share=str(t),
        assignments=len(assignments),
    )


def close_list(values, expected):
    """Only browser display computations receive a floating-point tolerance."""
    return (
        isinstance(values, list)
        and len(values) == len(expected)
        and all(
            type(v) in (float, int) and math.isfinite(v) and abs(v - float(e)) <= 1e-12
            for v, e in zip(values, expected, strict=True)
        )
    )


def verify_report(report, hashes, strings, rows):
    """Check a report as a numerical witness, independently of its claimed origin."""
    x = rows[0]
    k = report["selection"]
    check(type(k) is int and 1 <= k <= 6, "Invalid run")
    y = rows[k] if k < 6 else [min(col) for col in zip(*rows, strict=True)]
    q = report["normalizedWeights"]
    check(
        isinstance(q, list)
        and len(q) == 4
        and all(type(v) in (int, float) and 0 <= v <= 1 for v in q)
        and abs(sum(q) - 1) <= 1e-12,
        "Invalid weights",
    )
    totals = [sum(F(str(v)) * a for v, a in zip(q, row, strict=True)) for row in (x, y)]
    check(close_list(report["weightedKL"], totals), "Weighted KL mismatch")
    check(close_list(report["conditionalRange"], extrema(y, list(edges(x)))), "Range mismatch")
    scale = 10**20
    gaps = [
        [(b - F("1.08") * a + F(".085")) * scale for a, b in zip(x, row, strict=True)]
        for row in rows
    ]
    expected = dict(
        schema="vsa.table1.v1",
        revision=REV,
        hashes=hashes,
        tasks=TASKS,
        rows=strings,
        baseline="0.4409",
        candidate="0.3473",
        roundingHalfWidth="0.00005",
        selection=k,
        normalizedWeights=q,
        weightedKL=report["weightedKL"],
        conditionalRange=report["conditionalRange"],
        proof=dict(
            integerScale=str(scale),
            slack=[list(map(str, g)) for g in gaps],
            lower=0.391118,
            upper=0.34735,
        ),
    )
    check(report == expected, "Report metadata, measurements or proof differ")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, help="Local AI-Scientist Git checkout")
    parser.add_argument("--report", type=Path, help="JSON exported from replay.html")
    args = parser.parse_args()
    try:
        hashes, strings = pinned(args.source)
        rows = [list(map(F, r)) for r in strings]
        result = certify(rows)
        if args.report:
            with args.report.open("rb") as stream:
                raw = stream.read(65537)
            check(len(raw) <= 65536, "Report exceeds 64 KiB")
            verify_report(json.loads(raw, object_pairs_hook=unique), hashes, strings, rows)
        print(
            json.dumps(
                dict(git_checked=bool(args.source), report_checked=bool(args.report), **result),
                indent=2,
            )
        )
    except (
        OSError,
        ValueError,
        TypeError,
        KeyError,
        IndexError,
        ArithmeticError,
        RecursionError,
        subprocess.CalledProcessError,
    ) as exc:
        parser.error(str(exc))


if __name__ == "__main__":
    main()
