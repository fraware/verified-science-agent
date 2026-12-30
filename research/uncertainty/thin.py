"""Sample a tree from the two-mode optimal low-rank strategy.

The caller supplies randomness independent of the oracle. The search assumes
downward closure and a failure of size at most r+1 in every failed panel.
See formal/Sharp.md for the two sample-size thresholds.
"""
from fractions import Fraction
from itertools import combinations
from math import ceil, comb
from random import Random
from typing import Callable

Panel = frozenset[int]


def limits(n: int, r: int) -> tuple[int, int]:
    if r == 1 and n >= 2:
        return 4 * (n - 1).bit_length(), n
    if not 2 <= r <= n // 2:
        raise ValueError("use 1 <= r <= n//2")
    width = comb(n, r)
    return width - comb(n - r - 1, r), width


def draw(n: int, r: int, size: int, rng: Random):
    """Fixed-cardinality sample with uniform one-point marginals."""
    low, width = limits(n, r)
    if not low <= size <= width:
        raise ValueError("outside the anchor construction")
    order = rng.sample(range(n), n)
    anchor = frozenset(order[:r + 1])
    panels = [frozenset(c) for c in combinations(order, r)]
    panels.sort(key=lambda t: t.isdisjoint(anchor))
    return frozenset(order[:r]), panels[:size], panels[size:]


def run(n: int, r: int, core: Panel, selected: list[Panel], guess: Panel | None,
        oracle: Callable[[Panel], bool]) -> tuple[Panel | None, int]:
    """Run one seed. Use draw to satisfy the incidence and star conditions."""
    cap = len(selected) + int(guess is None)
    used = 0

    def ask(t):
        nonlocal used
        if used >= cap:
            raise RuntimeError("seed exceeded its cap")
        used += 1
        passed = oracle(t)
        if type(passed) is not bool:
            raise TypeError("expected a Boolean")
        return passed

    full = frozenset(range(n))
    saved = []
    best = guess
    if r == 1 and guess is None:
        # Cover the selected singletons in pairs. A failure supplies the
        # incumbent. If all pass, only the no-singleton case needs recovery.
        labels = [next(iter(t)) for t in selected]
        for j in range(0, len(labels), 2):
            block = frozenset(labels[j:j + 2])
            if not ask(block):
                best = block
                break
            saved.append(block)
        else:
            if ask(full):
                return None, used
            lo, hi = 1, n
            while hi - lo > 1:
                mid = (lo + hi) // 2
                if ask(frozenset(range(mid))):
                    lo = mid
                else:
                    hi = mid
            options = list(range(lo))
            while len(options) > 1:
                mid = len(options) // 2
                if ask(frozenset([lo, *options[:mid]])):
                    options = options[mid:]
                else:
                    options = options[:mid]
            return frozenset([lo, options[0]]), used
    elif guess is None:
        for i in sorted(full - core):
            a = core | {i}
            if not ask(a):
                best = a
                break
            saved.append(a)
        else:
            if ask(full):
                return None, used
            best, forced = full, frozenset()
            for i in range(n):
                if len(best) <= r + 1:
                    break
                smaller = best - {i}
                if ask(smaller):
                    forced = forced | {i}
                    if len(forced) == r + 1:
                        best = forced
                        break
                else:
                    best = smaller
    for j in range(r, -1, -1):
        layer = selected if j == r else map(frozenset, combinations(range(n), j))
        for t in layer:
            if any(t <= a for a in saved):
                continue
            if not ask(t):
                best = t
                break
            saved.append(t)
        else:
            break
    return best, used


def coin(p: Fraction, rng: Random) -> bool:
    return rng.randrange(p.denominator) < p.numerator


def search(n: int, r: int, p: Fraction, rng: Random,
           oracle: Callable[[Panel], bool], *, expected=False):
    """Output and number of probes. Decline parameters outside proved ranges."""
    if not isinstance(p, Fraction) or not 0 < p <= 1:
        raise ValueError("p must be an exact Fraction in (0,1]")
    low, width = limits(n, r)
    if expected:
        mean = width + 1 - 1 / p
        if mean < low:
            raise ValueError("insufficient expected sample size")
        if not coin(p, rng):
            return frozenset(rng.sample(range(n), r)), 0
        size = int(mean) + int(coin(mean % 1, rng))
        core, chosen, _ = draw(n, r, size, rng)
        return run(n, r, core, chosen, None, oracle)
    k = ceil((width + 2) * p - 1)
    if not low + 1 <= k <= width - 1:
        raise ValueError("fixed cap outside the two-mode theorem")
    insured = coin(p, rng)
    core, chosen, rest = draw(n, r, k - int(insured), rng)
    return run(n, r, core, chosen, None if insured else rest[0], oracle)
