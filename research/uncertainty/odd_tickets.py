"""Odd high-rank search. Labels are bits 0..n-1, and None means feasible.

This is an executable counterpart to the mathematical ticket construction.
The Python implementation is tested separately from the Lean tree existence proof.
"""

from itertools import combinations
from math import comb
from random import Random


def layer(n, j):
    return tuple(sum(1 << x for x in t) for t in combinations(range(n), j))


def lists(n):
    if n < 5 or not n % 2:
        raise ValueError("use odd n >= 5")
    d = n // 2
    x = (1 << (d + 1)) - 1
    p = (1 << (d + 2)) - 1
    return layer(n, d) + (x,), tuple(t for t in layer(n, d + 1) if t != x) + (p, None)


def draw(n, k, rng: Random):
    d = n // 2
    width = comb(n, d)
    if not width + 2 - d <= k <= width + 1:
        raise ValueError("budget outside the proven interval")
    left, right = lists(n)
    # A uniform index subset couples both ticket lists.
    keep = sorted(rng.sample(range(width + 1), k))
    return tuple(left[i] for i in keep), tuple(right[i] for i in keep)


def run(n, seed, passes):
    """Run one pair of retained lists. Return the selected answer and actual query count."""
    left, right = seed
    k = len(left)
    d = n // 2
    width = comb(n, d)
    a, b = lists(n)
    x, p = a[-1], b[-2]
    if not width + 2 - d <= k <= width + 1:
        raise ValueError("budget outside the proven interval")
    if len(set(left)) != k or len(right) != k or len(set(right)) != k:
        raise ValueError("invalid ticket counts")
    if not set(left) <= set(a) or not set(right) <= set(b):
        raise ValueError("unknown ticket")
    known = []
    calls = 0

    def ask(t):
        nonlocal calls
        if calls >= k:
            raise RuntimeError("depth invariant violated")
        calls += 1
        if passes(t):
            known.append(t)
            return True
        return False

    def first_failure(items):
        for t in items:
            if not any(t & y == t for y in known) and not ask(t):
                return t
        return None

    def descend(j, incumbent):
        for level in range(j, -1, -1):
            t = first_failure(layer(n, level))
            if t is None:
                break
            incumbent = t
        return incumbent

    def scan(items, fallback, level):
        guess = fallback if fallback in items else items[-1]
        failed = first_failure(t for t in items if t != guess)
        if failed is None:
            return guess
        return descend(level - 1, failed)

    if not ask(x):
        answer = scan(left, x, d)
    elif None in right and ask(p):
        q = (1 << (d + 3)) - 1
        answer = descend(n, None) if ask(q) else descend(d + 2, q)
    else:
        answer = scan(tuple(t for t in right if t is not None), p, d + 1)
    return answer, calls
