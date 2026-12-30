"""Reconstruct Table 1 weight mismatch by exact transport vertex enumeration.

Only Python's standard library is needed. --source reads Git blobs without
importing checkout code or consulting the replay, Lean constants or ledger.
"""

import argparse
import hashlib
import json
import subprocess
from fractions import Fraction as F
from itertools import combinations, product
from pathlib import Path

REVISION = "22eb79b747d6df6cef821d495b5e99996c9771ee"
FOLDER = "example_papers/grid_based_noise_adaptation"
X = F("0.44085"), F("0.44095")
Y = F("0.34725"), F("0.34735")
TASKS = ("circle", "dino", "line", "moons")


def unique(items):
    mapping = dict(items)
    if len(items) != len(mapping):
        raise ValueError("Duplicate JSON field")
    return mapping


def load(source):
    if source is None:
        html = Path(__file__).with_name("replay.html").read_text(encoding="utf-8")
        data = html.split('<script type="application/json" id="archive">')[1].split("</script>")[0]
        archive = json.loads(data, object_pairs_hook=unique)
        files = [s.encode() for s in archive["files"]]
        if [hashlib.sha256(s).hexdigest() for s in files] != archive["hashes"]:
            raise ValueError("Embedded files differ from recorded digests")
    else:
        files = [
            subprocess.check_output(
                ["git", "-C", str(source), "show", f"{REVISION}:{FOLDER}/run_{i}/final_info.json"]
            )
            for i in range(6)
        ]
    if len(files) != 6:
        raise ValueError("Expected six summaries")
    rows = []
    for blob in files:
        row = json.loads(blob, parse_float=F, object_pairs_hook=unique)
        if sorted(row) != list(TASKS):
            raise ValueError("Unexpected dataset names")
        values = tuple(row[k]["means"]["kl_divergence"] for k in TASKS)
        if any(not isinstance(v, F) or v <= 0 for v in values):
            raise ValueError("Expected positive decimal KL values")
        rows.append(values)
    return rows, [hashlib.sha256(s).hexdigest() for s in files]


def vertices(points, x_bounds, y_bounds):
    """Enumerate vertices of a simplex intersected with two closed strips.

    One positive coordinate needs no active strip. With two we need one
    boundary, with three we need both. Rank-deficient systems reduce to
    smaller supports, already included. The caller checks both intervals.
    """
    for p in points:
        yield ((p, F(1)),)
    for p, q in combinations(points, 2):
        for axis, bounds in enumerate((x_bounds, y_bounds)):
            if p[axis] == q[axis]:
                continue
            for edge in bounds:
                t = (edge - p[axis]) / (q[axis] - p[axis])
                if 0 < t < 1:
                    yield ((p, 1 - t), (q, t))
    for p, q, r in combinations(points, 3):
        a, b = q[0] - p[0], r[0] - p[0]
        c, d = q[1] - p[1], r[1] - p[1]
        det = a * d - b * c
        if not det:
            continue
        for x, y in product(x_bounds, y_bounds):
            u, v = x - p[0], y - p[1]
            t, s = (d * u - b * v) / det, (a * v - c * u) / det
            if t > 0 and s > 0 and t + s < 1:
                yield ((p, 1 - t - s), (q, t), (r, s))


def solve(x, y, x_bounds=X, y_bounds=Y):
    """Minimize mass off the diagonal over all compatible couplings."""
    n = len(x)
    if not 1 <= n <= 4 or len(y) != n:
        raise ValueError("Expected one to four aligned tasks")
    if any(type(z) not in (int, F) for row in (x, y, x_bounds, y_bounds) for z in row):
        raise ValueError("Use exact rational inputs")
    if any(len(bounds) != 2 or bounds[0] > bounds[1] for bounds in (x_bounds, y_bounds)):
        raise ValueError("Invalid closed interval")
    points = [(F(x[i]), F(y[j]), i, j) for i, j in product(range(n), repeat=2)]
    best = None
    for support in vertices(points, x_bounds, y_bounds):
        a, b = (sum(p[k] * w for p, w in support) for k in range(2))
        if x_bounds[0] <= a <= x_bounds[1] and y_bounds[0] <= b <= y_bounds[1]:
            cost = sum((w for p, w in support if p[2] != p[3]), F(0))
            if best is None or cost < best[0]:
                best = cost, support
                if not cost:
                    break
    if best is None:
        return None
    cost, support = best
    left, right = [F(0)] * n, [F(0)] * n
    for (_, _, i, j), w in support:
        left[i] += w
        right[j] += w
    if sum(abs(u - v) for u, v in zip(left, right, strict=True)) / 2 != cost:
        raise ArithmeticError("Coupling has redundant moved mass")
    return cost, left, right


def certify(rows, indices):
    """Check a matching dual bound for every allowed run and dataset."""
    x = rows[0]
    y = tuple(min(rows[i][j] for i in indices) for j in range(len(x)))
    # An envelope alone is insufficient if it undershoots the printed interval.
    # Require attainment and a lower bound over all runs, or fail closed.
    result = solve(x, y)
    if result is None:
        raise ValueError("No compatible envelope witness")
    cost, left, right = result
    m = (y[1] - y[0]) / (x[1] - x[0])
    c = y[0] - m * x[0]
    lo, cap = min(y), max(y)
    if (
        m < 0
        or lo >= cap
        or any(
            m * x[j] + c > min(rows[i][j], cap) or rows[i][j] < lo
            for i in indices
            for j in range(len(x))
        )
    ):
        raise ValueError("Unsupported dual bound")
    if cost * (cap - lo) != m * X[0] + c - Y[1]:
        raise ArithmeticError("Primal and dual disagree")
    return dict(
        total_variation=str(cost),
        reference=list(map(str, left)),
        candidate=list(map(str, right)),
        runs=[next(i for i in indices if rows[i][j] == v) for j, v in enumerate(y)],
        slope=str(m),
        intercept=str(c),
        floor=str(lo),
        cap=str(cap),
    )


def report(source=None):
    rows, hashes = load(source)
    return dict(
        schema="vsa.weight-shift.v1",
        revision=REVISION,
        sha256=hashes,
        tasks=list(TASKS),
        reference_bounds=list(map(str, X)),
        candidate_bounds=list(map(str, Y)),
        run_4=certify(rows, [4]),
        relaxed=certify(rows, range(6)),
    )


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--source", type=Path)
    print(json.dumps(report(cli.parse_args().source), indent=2, sort_keys=True))
