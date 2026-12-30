"""Subset feasibility queries. The caller guarantees downward closure."""
from itertools import combinations


def isolate(panel, fits):
    """Shrink a known failure to inclusion minimality with prefix queries."""
    mandatory = frozenset()
    pool = sorted(panel)
    while fits(mandatory):
        if not pool:
            raise ValueError("Expected an infeasible panel")
        lo, hi = 0, len(pool)
        while hi - lo > 1:
            mid = (lo + hi) // 2
            if fits(mandatory.union(pool[:mid])):
                lo = mid
            else:
                hi = mid
        mandatory |= {pool[lo]}
        pool = pool[:lo]
    return mandatory


def smallest(panel, fits, dimension):
    """Return one minimum cardinality failure, or None.

    Promise: every minimal failure has size at most dimension + 1.
    A smaller supplied bound invalidates the minimum guarantee.
    """
    if type(dimension) is not int or dimension < 0:
        raise ValueError("Invalid dimension")
    panel = frozenset(panel)
    if fits(panel):
        return None
    for k in range(min(len(panel), dimension + 1)):
        for t in combinations(sorted(panel), k):
            if not fits(frozenset(t)):
                return frozenset(t)
    result = isolate(panel, fits)
    if len(result) > dimension + 1:
        raise ValueError("Conflict exceeds promised bound")
    return result


def _extend(transversals, edge):
    candidates = set()
    for t in transversals:
        if t & edge:
            candidates.add(t)
        else:
            candidates.update(t | {i} for i in edge)
    kept = []
    for t in sorted(candidates, key=lambda x: (len(x), sorted(x))):
        if not any(s <= t for s in kept):
            kept.append(t)
    return kept


def discover(panel, fits):
    """Return all minimal failures and maximal successes. Exponential space."""
    panel = frozenset(panel)
    edges, passed = [], set()
    hits = [frozenset()]
    while True:
        for t in hits:
            a = panel - t
            if a in passed:
                continue
            if fits(a):
                passed.add(a)
            else:
                edge = isolate(a, fits)
                edges.append(edge)
                hits = _extend(hits, edge)
                break
        else:
            return frozenset(edges), frozenset(passed)
