"""Optimize reference distributions for odd fixed-depth games.

SciPy proposes weights. Fraction arithmetic verifies both sides on the
restricted game. Run with Python 3.10+ and SciPy, without -O.
"""

from fractions import Fraction
from functools import cache
from math import comb, lcm

from scipy.optimize import linprog


def optimize(n, rank, k):
    """Price a finite family of defect, threshold and feasibility oracles.

    The first n+1 coordinates count surviving defects, one per j-subset.
    A defect at j accepts all sets of size <= j except its distinguished set.
    The next n coordinates represent thresholds failing from size j+1 on.
    The final coordinate is feasibility. Duplicates are harmless.
    """
    if n < 1 or rank < 0 or k < 0:
        raise ValueError("invalid instance")
    defects = tuple(comb(n, j) if j <= rank or (j >= n - 1 and j <= rank + 1)
                    else 0 for j in range(n + 1))
    start = defects + tuple(int(j <= rank) for j in range(n)) + (1,)
    m = len(start)

    @cache
    def splits(state):
        pairs = set()
        for j in range(n + 1):
            # A previously excluded j-set also gives a threshold-only query.
            for hit in (0, 1):
                if hit > state[j] or (not hit and state[j] == comb(n, j)):
                    continue
                left = (state[:j] + (hit,) + (0,) * (n - j)
                        + state[n + 1:n + 1 + j] + (0,) * (n + 1 - j))
                if 0 < sum(left) < sum(state):
                    pairs.add((left, tuple(x - y for x, y in zip(state, left, strict=True))))
        return sorted(pairs)

    @cache
    def stops(state):
        rows = []
        for j in range(n + 1):
            row = [0] * m
            row[j] = int(state[j] > 0)
            if j:
                row[n + j] = state[n + j]
            rows.append(tuple(row))
        rows.append((0,) * (m - 1) + (state[-1],))
        return rows

    def price(weights):
        def score(row):
            return sum(x * y for x, y in zip(row, weights, strict=True))

        @cache
        def best(state, depth):
            result = max((score(row), row) for row in stops(state))
            if depth:
                for a, b in splits(state):
                    x, u = best(a, depth - 1)
                    y, v = best(b, depth - 1)
                    if x + y > result[0]:
                        result = x + y, tuple(i + j for i, j in zip(u, v, strict=True))
            return result

        result = best(start, k)
        best.cache_clear()
        return result

    def exact(x):
        return Fraction(float(x)).limit_denominator(10**6)

    rows = list(stops(start))
    for _ in range(500):
        lp = linprog([0] * m + [1], [row + (-1,) for row in rows], [0] * len(rows),
                     [start + (0,)], [1], method="highs", options={"dual_feasibility_tolerance": 1e-9,
                                              "primal_feasibility_tolerance": 1e-9})
        if not lp.success:
            raise ArithmeticError(lp.message)
        w = [exact(x) for x in lp.x[:-1]]
        scale = lcm(*(x.denominator for x in w))
        weight = tuple(int(scale * x) for x in w)
        # Intermediate bases sometimes exceed the reconstruction denominator.
        # Renormalize the proposed nonnegative weights before pricing. Only an
        # exact match with a feasible rational mixture certifies termination.
        scale = sum(x * y for x, y in zip(weight, start, strict=True))
        if min(weight) < 0 or scale <= 0:
            raise ArithmeticError("failed rational normalization")
        value, row = price(weight)
        if Fraction(value, scale) > exact(lp.fun):
            if row in rows:
                raise ArithmeticError("stalled pricing")
            rows.append(row)
            continue
        mix = [exact(-x) for x in lp.ineqlin.marginals]
        if min(mix) < 0 or sum(mix) != 1:
            raise ArithmeticError("failed mixture normalization")
        for j, count in enumerate(start):
            mass = sum(a * b[j] for a, b in zip(mix, rows, strict=True))
            if scale * mass < value * count:
                raise ArithmeticError("failed exact primal test")
        return Fraction(value, scale), weight, value, scale
    raise ArithmeticError("column generation limit reached")


if __name__ == "__main__":
    for depth in range(2, 12):
        print(depth, *optimize(5, 4, depth))
