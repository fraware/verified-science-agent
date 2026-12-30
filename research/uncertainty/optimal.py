"""Direct subset search implementing the width proof. Python 3.10+, no dependencies.

Labels are the integers 0,...,n-1. The oracle receives a frozenset and returns a
bool indicating feasibility. It must be downward closed and every failure must
contain a failure of size at most r+1. A callback exception propagates. Checking
the promise itself would consume additional queries and is left to the caller.
"""
from functools import lru_cache
from itertools import combinations
from math import comb
from typing import Callable

Panel = frozenset[int]


def _prefix(vertices: list[int], pairs: int, sentinel: bool, ask: Callable[[Panel], bool]) -> Panel | None:
    """Search ordered passing blocks after certifying all singletons."""
    n = len(vertices)

    @lru_cache(None)
    def plan(i, j):
        if j == i + 1:
            candidates = min(2 * pairs, i // 2 * 2)
            return (0 if i == n else (candidates - 1).bit_length()), i
        return min((1 + max(plan(i, c)[0], plan(c, j)[0]), c) for c in range(i + 1, j))

    i, j = 2, n + int(sentinel)
    while j > i + 1:
        _, c = plan(i, j)
        if ask(frozenset(vertices[:c])):
            i = c
        else:
            j = c
    if i == n:
        return None
    return _partner(vertices[i], vertices[:min(2 * pairs, i // 2 * 2)], ask)


def _partner(vertex, options, ask):
    """The options pass together and at least one fails with vertex."""
    while len(options) > 1:
        mid = len(options) // 2
        options = options[mid:] if ask(frozenset([vertex, *options[:mid]])) else options[:mid]
    return frozenset([vertex, options[0]])


def _pairs(n, ask):
    vertices = list(range(n))
    h = n // 2
    for i in range(0, 2 * h, 2):
        pair = frozenset([i, i + 1])
        if not ask(pair):
            # A singleton hit needs an empty-set test only if no earlier
            # pass has established that the empty set passes.
            for x in range(i, n):
                if not ask(frozenset([x])):
                    if x == 0 and not ask(frozenset()):
                        return frozenset()
                    return frozenset([x])
            return pair
    if n >= 20:
        if n % 2 and not ask(frozenset([n - 1])):
            return frozenset([n - 1])
        if ask(frozenset(vertices)):
            return None
        lo, hi = 1, n
        while hi - lo > 1:
            mid = (lo + hi) // 2
            if ask(frozenset(vertices[:mid])):
                lo = mid
            else:
                hi = mid
        return _partner(lo, vertices[:lo], ask)
    if n == 8:
        if ask(frozenset(vertices[:6])):
            return _prefix(vertices[::-1], 1, True, ask)
        return _prefix(vertices[:6], 3, False, ask)
    if n % 2:
        size = 3 if n == 5 else 5
        if not ask(frozenset(vertices[-size:])):
            if not ask(frozenset([n - 1])):
                return frozenset([n - 1])
            return _prefix(vertices[-size:], size // 2, False, ask)
        h = (n - size) // 2
    return _prefix(vertices, h, True, ask)


def search(n: int, r: int, passes: Callable[[Panel], bool]) -> Panel | None:
    """Recover a minimum-cardinality failure or None. Enforce the minimax cap."""
    if type(n) is not int or type(r) is not int or n < 2 or r < 1:
        raise ValueError("Expected integer n >= 2 and r >= 1")
    budget = comb(n, min(r, n // 2)) + 1
    full = frozenset(range(n))

    def ask(a):
        nonlocal budget
        if not budget:
            raise RuntimeError("Query cap exhausted. Check the oracle promise.")
        budget -= 1
        passed = passes(a)
        if type(passed) is not bool:
            raise TypeError("Feasibility must be a bool")
        return passed

    if r == 1 and n >= 4:
        return _pairs(n, ask)

    # At most one pass per remaining chain above the middle. Below it a
    # successful query removes the tested panel and all its subsets.
    passed = []
    best = None
    if r >= n // 2:
        for j in range(n // 2 + 1, (n + 1) // 2 + 2):
            a = frozenset(range(j))
            if not ask(a):
                best = a
                break
            passed.append(a)
        level = n if best is None else len(best) - 1
    else:
        core = frozenset(range(r))
        for i in range(r, n):
            a = core | {i}
            if not ask(a):
                best = a
                break
            passed.append(a)
        if best is None:
            if ask(full):
                return None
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
        level = r

    for j in range(level, -1, -1):
        for labels in combinations(range(n), j):
            a = frozenset(labels)
            if any(a <= t for t in passed):
                continue
            if not ask(a):
                best = a
                break
            passed.append(a)
        else:
            return best
    return best
