"""Small exact minimax solver for joint rounding intervals, Python 3.10+."""

import argparse
import json
from fractions import Fraction as F
from itertools import combinations
from pathlib import Path


def linear(matrix, rhs):
    """Solve a small square rational system. Return None on rank deficiency."""
    a = [[*row, b] for row, b in zip(matrix, rhs, strict=True)]
    for i in range(len(a)):
        pivot = next((k for k in range(i, len(a)) if a[k][i]), None)
        if pivot is None:
            return None
        a[i], a[pivot] = a[pivot], a[i]
        a[i] = [F(v) / a[i][i] for v in a[i]]
        for k, row in enumerate(a):
            if k != i and row[i]:
                a[k] = [v - row[i] * w for v, w in zip(row, a[i], strict=True)]
    return [row[-1] for row in a]


def dot(a, b):
    return sum(x * y for x, y in zip(a, b, strict=True))


def solve(values, intervals):
    """Minimize the largest interval violation over one shared probability vector.

    Each entry of the loss matrix is a signed distance to one face.
    Return only after a primal witness and a dual certificate agree exactly.
    """
    if not 1 <= len(values) <= 6 or len(intervals) != len(values):
        raise ValueError("Expected 1–6 paired rows and intervals")
    n = len(values[0])
    if not 1 <= n <= 4 or any(len(row) != n for row in values):
        raise ValueError("Expected 1–4 common tasks")
    if any(type(x) not in (int, F) for r in [*values, *intervals] for x in r):
        raise ValueError("Provide exact rational values")
    loss = []
    for row, (lo, hi) in zip(values, intervals, strict=True):
        if lo > hi:
            raise ValueError("Inverted interval")
        loss.extend(([lo - v for v in row], [v - hi for v in row]))
    # A basic solution uses k positive tasks and k binding faces.
    for k in range(1, min(n, len(loss)) + 1):
        for tasks in combinations(range(n), k):
            for faces in combinations(range(len(loss)), k):
                block = [[loss[i][j] for j in tasks] for i in faces]

                def equalize(matrix, k=k):
                    return linear([[*r, -1] for r in matrix] + [[1] * k + [0]], [0] * k + [1])

                primal = equalize(block)
                if primal is None or min(primal[:-1]) < 0:
                    continue
                weights = [F(0)] * n
                for j, w in zip(tasks, primal[:-1], strict=True):
                    weights[j] = w
                gap = primal[-1]
                if max(dot(weights, row) for row in loss) > gap:
                    continue
                dual = equalize(zip(*block, strict=True))
                if dual is None or min(dual[:-1]) < 0 or dual[-1] != gap:
                    continue
                prices = [F(0)] * len(loss)
                for i, c in zip(faces, dual[:-1], strict=True):
                    prices[i] = c
                if min(dot(prices, col) for col in zip(*loss, strict=True)) < gap:
                    continue
                return dict(
                    radius=str(max(F(0), gap)),
                    signed_gap=str(gap),
                    weights=list(map(str, weights)),
                    face_weights=list(map(str, prices)),
                )
    raise ArithmeticError("No matching primal and dual certificates")


def report(source=None):
    import shift

    rows, hashes = shift.load(source)
    printed = ["0.4409", "0.4221", "0.3934", "0.3473"]
    eps = F(1, 20000)
    intervals = [(F(x) - eps, F(x) + eps) for x in printed]
    panels = []
    for choice in [1, 2]:
        runs = [0, choice, 3, 4]
        result = solve([rows[i] for i in runs], intervals)
        panels.append(dict(runs=runs, **result))
    return dict(
        schema="vsa.joint-panel.v1",
        revision=shift.REVISION,
        sha256=hashes,
        tasks=list(shift.TASKS),
        printed=printed,
        panels=panels,
    )


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--source", type=Path)
    print(json.dumps(report(cli.parse_args().source), indent=2, sort_keys=True))
