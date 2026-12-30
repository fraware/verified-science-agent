"""Subset feasibility queries. The caller guarantees downward closure."""
from itertools import combinations
from math import comb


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
    labels = sorted(panel)
    n = len(labels)
    if not n:
        return None if fits(panel) else panel
    r = min(dimension, n)
    if not r:
        return None if fits(panel) else isolate(panel, fits)
    paid, candidate = set(), None
    for start in range(0, n-r, r+1):
        block = labels[start:start+r+1]
        if not fits(frozenset(block)):
            candidate = frozenset(block)
            break
        paid.update(combinations(block, r))
    for t in combinations(labels, r):
        if t in paid or fits(frozenset(t)):
            continue
        if labels[0] in t:
            for k in range(r):
                for sub in combinations(labels, k):
                    if not fits(frozenset(sub)):
                        return frozenset(sub)
        return frozenset(t)
    if candidate is not None:
        return candidate
    if r == n or fits(panel):
        return None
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


def tight_regime(n, r):
    """Sufficient finite conditions for worst-case cost exactly C(n,r)+1."""
    if not 0 < r < n:
        return False
    blocks = n//(r+1)
    return (blocks*r >= (r+1)*(1+(n-1).bit_length())+1 and
            blocks + comb(n-1, r-1) + sum(comb(n, k) for k in range(r))
            <= comb(n, r)+1)


def sparse(panel, fits, rank):
    """Learn just the conflicts with a promised maximum cardinality.

    Keep labels outside discovered edges together. A passed trace remains
    valid as the outside set shrinks. The rank promise is essential.
    """
    if type(rank) is not int or rank < 0:
        raise ValueError("Invalid rank")
    panel = frozenset(panel)
    seen, passed, edges = set(), set(), set()
    while True:
        outside = panel - seen
        for trace in (frozenset(t) for i in range(min(rank, len(seen))+1)
                      for t in combinations(sorted(seen), i)):
            if trace in passed or any(e <= trace for e in edges):
                continue
            query = trace | outside
            if fits(query):
                passed.add(trace)
            else:
                edge = isolate(query, fits)
                if len(edge) > rank:
                    raise ValueError("Conflict exceeds promised bound")
                edges.add(edge)
                seen.update(edge)
                break
        else:
            return frozenset(edges)
