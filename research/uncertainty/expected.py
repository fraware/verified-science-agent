"""Exact expected-cost frontier by pricing both hits and path lengths.

Usage: python research/uncertainty/expected.py
Small games only. HiGHS proposes bases. Each accepted segment has an exact
upper mixture at both endpoints and the same exact supporting line below.
"""
from fractions import Fraction as Q
from functools import lru_cache
import json
from math import lcm

from scipy.optimize import linprog

from mixed_game import Game


def price(game, benefit, charge):
    """Integer Bellman recursion. No depth constraint or repeated tests."""
    rate = [(a / mask.bit_count(), b / mask.bit_count(), mask)
            for a, b, mask in zip(benefit, charge, game.orbits, strict=True)]
    scale = lcm(*(x.denominator for a, b, _ in rate for x in (a, b)))
    rates = [(int(a * scale), int(b * scale), mask) for a, b, mask in rate]

    @lru_cache(None)
    def reward(state):
        return sum(a * (state & mask).bit_count() for a, _, mask in rates)

    @lru_cache(None)
    def solve(state):
        hits = max((state & mask for mask in game.answers), key=reward)
        best = reward(hits), hits, (0,) * len(rates)
        if best[0] == reward(state):
            return best
        sizes = tuple((state & mask).bit_count() for _, _, mask in rates)
        fee = sum(b * k for (_, b, _), k in zip(rates, sizes))
        if best[0] >= reward(state) - fee:
            return best
        for child in {state & q for q in game.queries} - {state, 0}:
            left, right = solve(child), solve(state ^ child)
            value = left[0] + right[0] - fee
            if value > best[0]:
                best = (value, left[1] | right[1],
                        tuple(x + y + k for x, y, k in zip(left[2], right[2], sizes)))
        return best

    value, hits, counts = solve(game.full)
    result = (Q(value, scale), tuple(game.rates(hits)),
              tuple(Q(k, mask.bit_count()) for k, mask in zip(counts, game.orbits)))
    solve.cache_clear()
    reward.cache_clear()
    return result


def dot(a, b):
    return sum(x * y for x, y in zip(a, b, strict=True))


def frontier(game):
    """Recover every linear piece by testing intersections of exact supports."""
    m = len(game.orbits)
    columns = [price(game, [Q(1)] * m, [Q(0)] * m)[1:]]

    @lru_cache(None)
    def oracle(p):
        while True:
            size = len(columns)
            rows = [[-float(h[i]) for h, _ in columns] + [0] for i in range(m)]
            rows += [[float(c[i]) for _, c in columns] + [-1] for i in range(m)]
            lp = linprog([0] * size + [1], A_ub=rows, b_ub=[-float(p)] * m + [0] * m,
                         A_eq=[[1] * size + [0]], b_eq=[1],
                         bounds=[(0, None)] * size + [(None, None)], method="highs")
            if not lp.success:
                raise ArithmeticError(lp.message)
            w = [Q(float(x)).limit_denominator(10**6) for x in lp.x[:-1]]
            dual = [Q(float(-x)).limit_denominator(10**6) for x in lp.ineqlin.marginals]
            if min(w + dual) < 0 or sum(w) != 1 or sum(dual[m:]) != 1:
                raise ArithmeticError("reconstruction of masses failed")
            benefit, charge = dual[:m], dual[m:]
            reward, h, c = price(game, benefit, charge)
            if reward != dot(benefit, h) - dot(charge, c):
                raise ArithmeticError("pricing discrepancy")
            hits = [dot(w, col) for col in zip(*(x for x, _ in columns))]
            costs = [dot(w, col) for col in zip(*(y for _, y in columns))]
            if min(hits) < p:
                raise ArithmeticError("primal infeasible")
            slope = sum(benefit)
            if max(costs) == p * slope - reward:
                return slope, -reward
            if (h, c) in columns:
                raise ArithmeticError("unclosed duality gap")
            columns.append((h, c))

    def pieces(left, right):
        a, b = left
        c, d = right
        if left == right:
            return [left]
        cross = (b - d) / (c - a)
        e, f = mid = oracle(cross)
        if e * cross + f == a * cross + b:
            return [left, right]
        if not a < e < c:
            raise ArithmeticError("invalid supporting slopes")
        return pieces(left, mid)[:-1] + pieces(mid, right)

    return pieces(oracle(Q(0)), oracle(Q(1)))


if __name__ == "__main__":
    print(json.dumps({f"{n},{r}": frontier(Game(n, r))
                      for n in range(2, 5) for r in range(1, n)}, default=str, indent=2))

