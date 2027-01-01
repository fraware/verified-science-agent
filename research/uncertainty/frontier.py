"""Nine labels, high rank. Exact dual and matching executable lotteries.

All probability and coverage calculations use integers or fractions.
No optimizer, floating point, external data or network is needed for replay.
"""
from fractions import Fraction
from functools import cache
from itertools import combinations
from math import ceil, comb, lcm
from pathlib import Path
from random import Random
from runpy import run_path

_band = run_path(str(Path(__file__).with_name("band.py")))
Band, cells, canonical, elements, family = (
    _band[name] for name in ("Band", "cells", "canonical", "elements", "family"))

G = Band(4)
SIZES = tuple(map(len, G.layer))


def parameters(k):
    """Return the target and the upper pivot masses divided by the target."""
    if not 4 <= k <= 38:
        raise ValueError("budget outside 4..38")
    z = {9: Fraction(1)}
    for j in (8, 7, 6):
        z[j] = max(Fraction(1), (SIZES[j]+z[j+1])/(k+5-j))
    p = {4: Fraction(43, 1608), 5: Fraction(156, 4337)}.get(k, 2*k/(253+z[6]))
    return p, z


def prices(k):
    """Defect coefficients followed by threshold coefficients (9 is feasible)."""
    if k == 4:
        return [1,1,1,4,4,4,2,1,1,0, 0,0,0,0,0,2,1,0,1,1]
    if k == 5:
        return [0,0,0,24,24,24,6,2,1,0, 0,0,0,0,0,18,4,1,1,1]
    end = 8 if k < 13 else 7
    a, b = [0]*10, [0]*10
    a[4] = a[5] = 1
    for j in range(6, end+1):
        a[j] = a[j-1]*Fraction(1, k+5-j)
    for j in range(5, end):
        b[j] = a[j]-a[j+1]
    b[end] = b[9] = a[end]
    scale = lcm(*(x.denominator for x in a))
    return [int(x*scale) for x in a+b]


def upper(k):
    """Optimize deterministic score over a relaxation of all transcripts."""
    w = prices(k)
    if min(w) < 0 or w[9]:
        raise ValueError("invalid reference weights")

    @cache
    def best(t, defects, pure):
        value = w[19] if 9 in pure else 0
        for j, count in enumerate(defects):
            value = max(value, (w[j] if count else 0)+(w[9+j] if j-1 in pure else 0))
        if t:
            for j in range(10):
                no = tuple(i for i in pure if i < j)
                yes = pure[len(no):]
                for hit in range(int(defects[j] > 0)+1):
                    if not hit and defects[j] == SIZES[j]:
                        continue
                    failed = defects[:j]+(hit,)+(0,)*(9-j)
                    passed = (0,)*j+(defects[j]-hit,)+defects[j+1:]
                    if (no or any(failed)) and (yes or any(passed)):
                        value = max(value, best(t-1, failed, no)+best(t-1, passed, yes))
        return value

    groups = tuple(size if w[i] else 0 for i, size in enumerate(SIZES))
    thresholds = tuple(j for j in range(10) if w[10+j])
    total = sum(w[10:])+sum(x*y for x, y in zip(w, groups))
    value = Fraction(best(k, groups, thresholds), total)
    best.cache_clear()
    return value


def modes(k):
    """Successive pivot continuations. The transition moves one free guess."""
    p, z = parameters(k)
    for j in range(5, 10):
        mass = 1-z[6]*p if j == 5 else (z[j]-z[j+1])*p if j < 9 else p
        if not mass:
            continue
        keep = [0]*11
        if j == 9:
            keep[5:] = [1]*6
        counts = [ceil(size*p) for size in SIZES]
        for i in range(5, 10):
            counts[i] = min(SIZES[i]-1, k+5-i-int(i < j)-keep[i+1]) if i <= j else 0
        counts[4] = k-keep[5]
        if k in (12, 38):
            h = 8 if k == 12 else 7
            if j == h:
                keep[h+1] = 1
            if j == 9:
                delta = (z[h]-1)*p
                yield mass-delta, j, keep.copy(), counts.copy()
                mass = delta
                keep[h+1] = 0
                counts[h] += 1
        if 6 <= j < 9:
            yield mass/2, j, keep.copy(), counts.copy()
            mass /= 2
            keep[5] = 1
            counts[4] -= 1
        yield mass, j, keep, counts


def candidate(row, seed):
    roots, pools = G.propose(row, seed)
    rng = Random(seed+718)
    for j in reversed(range(7)):
        order = [a for a in G.layer[j] if j <= 4 or a != roots[j]]
        rng.shuffle(order)
        above = tuple(elements(pools[j+1]))
        order.sort(key=lambda x: (j >= 4 and x & roots[j+1] != x,
                                  -sum(x & y == x for y in above)))
        pools[j] = family(order[:row[3][j]])
    return roots, pools


def band(k):
    """Return a checked lottery for use with G.run."""
    if not 6 <= k <= 38:
        raise ValueError("expected 6..38")
    p, _ = parameters(k)
    copies = 25 if k <= 10 else 2
    plans = []
    for row in modes(k):
        mass, last, keep, counts = row
        if mass <= 0 or any(keep[last+2:]) or any(counts[last+1:]):
            raise ValueError("invalid mode")
        seen = 0
        for seed in range(500):
            roots, pools = candidate(row, seed)
            for j, layer in enumerate(G.layer):
                if (roots[j] not in layer or pools[j].bit_count() != counts[j]
                        or pools[j] & ~family(layer) or j > 4 and pools[j] >> roots[j] & 1):
                    raise ValueError("invalid candidate")
            if G.depth(row, (roots, pools)) <= k:
                plans.append((mass/copies, row, (roots, pools)))
                seen += 1
                if seen == copies:
                    break
        if seen != copies:
            raise ValueError("insufficient witnesses")
    if sum(w for w, _, _ in plans) != 1 or sum(w*row[2][10] for w, row, _ in plans) < p:
        raise ValueError("mass or feasibility")
    for j, size in enumerate(SIZES):
        diag = sum(w*row[2][j] for w, row, _ in plans)
        ordinary = sum(w*pools[j].bit_count() for w, _, (_, pools) in plans)
        if ordinary+diag < size*p:
            raise ValueError(f"singleton deficit at {j}")
        if j <= 4:
            continue
        if diag < p:
            raise ValueError(f"pivot deficit at {j}")
        sources = [(w, canonical(9, roots[j], pools[j])) for w, _, (roots, pools) in plans]
        for cell in cells(9, j):
            hit = sum(w*sum(bool(a & pool) for a in cell) for w, pool in sources)
            if hit < p*len(cell):
                raise ValueError(f"pair deficit at {j}")
    return plans


def small_modes(k):
    """Integer masses. Each row specifies root, last pivot and terminal default."""
    if k == 4:
        # The first 185 tickets start at four, including 166 reaching six.
        return [(19,4,5,None), (166,4,6,None), (434,5,6,None), (559,5,7,None),
                (344,5,8,None), (43,5,8,511), (43,5,8,-1)]
    if k == 5:
        return [(528,5,5,None), (1677,5,6,None), (1352,5,7,None),
                (624,5,8,None), (156,5,9,-1)]
    raise ValueError("expected 4 or 5")


def scheme(k, ticket):
    p, _ = parameters(k)
    if not 0 <= ticket < p.denominator:
        raise ValueError("ticket out of range")
    rem = ticket
    for mass, first, last, default in small_modes(k):
        if rem < mass:
            break
        rem -= mass
    else:
        raise ValueError("missing ticket")
    keep = [0]*11
    keep[4] = int(ticket < (1397 if k == 4 else 4244))
    keep[5] = int(ticket < (803 if k == 4 else 1936))
    if ticket >= p.denominator-p.numerator:
        keep[6:last+1] = [1]*(last-5)
    counts = [0]*10
    if first == 4:
        counts[1:3] = [1,2]
    elif k == 4:
        counts[0 if ticket < 228 else 1 if ticket < 430 else 2] = 1
    else:
        counts[0 if ticket < 156 else 1] = 1
        counts[2] = 2
    counts[3] = k-1+int(first == 4)-keep[4]
    counts[4] = k-1-keep[5]
    for j in range(5, last+1):
        after = k-(j-4)-int(first == 4)
        counts[j] = after-keep[j+1] if j < last else after+int(default is None)
    if default == 511:
        keep[9] = 1
    keep[10] = int(default == -1)
    return first, last, default, tuple(keep), tuple(counts)


def below(x, j):
    return [a for a in G.layer[j] if a & x == a]


def scan(xs, fallback):
    """Nested tuples are (probe, failure, passage). A missing fallback reserves a guess."""
    if fallback is None:
        fallback, xs = xs[-1], xs[:-1]
    for x in reversed(xs):
        fallback = (x, x, fallback)
    return fallback


def small_tree(spec, rng):
    first, last, default, keep, counts = spec
    pivot = {5: rng.choice(G.layer[5])}
    pivot[4] = rng.choice(below(pivot[5], 4))
    pool = {4: rng.sample([a for a in below(pivot[5], 4) if a != pivot[4]], counts[4])}
    for j in range(5, last):
        # Size-biased parent draw. Each eligible incidence has the same mass.
        x = pivot[j]
        y = rng.choice([a for a in G.layer[j] if a != x])
        parent = y | (1 << rng.choice(list(elements(511 ^ y))))
        pivot[j+1] = parent
        pool[j] = rng.sample([a for a in below(parent, j) if a != x], counts[j])
    pool[last] = rng.sample([a for a in G.layer[last] if a != pivot[last]], counts[last])
    triples = rng.sample(below(pivot[4], 3), counts[3])
    pool[3] = triples
    # The first failed triple leads to a search restricted to its subsets.
    a = triples[0]
    pairs = rng.sample(below(a, 2), counts[2])
    low = pairs[0] if pairs else a
    extra = rng.choice(below(low, 1)) if counts[1] else 0
    if len(pairs) == 2:
        u, v = pairs
        lower = (u, (extra, extra, u), (v, v, a))
    else:
        test = pairs[0] if pairs else extra
        lower = (test, test, a)
    pool[2] = pairs
    if sum(counts[:2]):
        pool[extra.bit_count()] = [extra]
    low_tree = (a, lower, scan(triples[1:], pivot[4] if keep[4] else None))
    mid_tree = scan(pool[4], pivot[5] if keep[5] else None)
    high = scan(pool[last], default)
    for j in reversed(range(6, last+1)):
        high = (pivot[j], scan(pool[j-1], pivot[j] if keep[j] else None), high)
    if first == 4:
        tree = (pivot[4], low_tree, (pivot[5], mid_tree, high))
    else:
        tree = (pivot[5], (pivot[4], low_tree, mid_tree), high)
    return tree, pivot, pool


def draw_small(k, oracle, rng):
    """Return a minimum mask or None for feasibility, and the number of calls."""
    p, _ = parameters(k)
    tree = small_tree(scheme(k, rng.randrange(p.denominator)), rng)[0]
    calls = 0
    while isinstance(tree, tuple):
        x, no, yes = tree
        tree = yes if oracle(x) else no
        calls += 1
    return (None if tree == -1 else tree), calls


def check_small(k):
    p, _ = parameters(k)
    if sum(row[0] for row in small_modes(k)) != p.denominator:
        raise ValueError("bad ticket mass")
    hits = [0]*11
    diag = [0]*11
    for i in range(p.denominator):
        first, last, default, keep, counts = scheme(k, i)
        if (min(counts) < 0 or counts[4] > 4 or counts[3] > 4
                or any(counts[j] > j for j in range(5, last))):
            raise ValueError("invalid pool")
        for j in range(11):
            diag[j] += keep[j]
            hits[j] += keep[j]+(counts[j] if j < 10 else 0)
    if any(v < size*p.numerator for v, size in zip(hits, SIZES+(1,))):
        raise ValueError(("uncovered singleton", hits))
    if min(diag[4:]) < p.numerator or 5*diag[4] < 4*p.denominator:
        raise ValueError("insufficient retention")
    if 7*(hits[5]-diag[5]) < 4*(SIZES[5]-1)*p.numerator:
        raise ValueError("insufficient pair coverage")
    return hits, diag


def audit_small(k):
    """Check all ticket profiles, then stress actual labelled branches.

    One realization per ticket checks implementation invariants. The general
    argument for label choices is by containment, as given in Frontier.md.
    """
    check_small(k)
    rng = Random(701)
    p, _ = parameters(k)
    for ticket in range(p.denominator):
        spec = scheme(k, ticket)
        first, last, default, keep, counts = spec
        tree, pivot, pool = small_tree(spec, rng)
        if any(len(set(pool.get(j, []))) != counts[j] for j in range(10)):
            raise ValueError("wrong number of ordinary panels")
        if any(x.bit_count() != j or x == pivot.get(j) for j in pool for x in pool[j]):
            raise ValueError("invalid ordinary panel")
        if any(x & pivot[j+1] != x for j in range(3, last) for x in pool[j]):
            raise ValueError("invalid containment")

        def walk(node, yes, no):
            if isinstance(node, tuple):
                x, l, r = node
                if len(yes)+len(no) >= k or not 0 <= x < 512:
                    raise ValueError("illegal query")
                walk(l, yes, no+[x])
                walk(r, yes+[x], no)
                return
            if not no and keep[10] and node != -1:
                raise ValueError("feasibility failure")
            for j in range(10):
                if any(x.bit_count() < j for x in no):
                    continue
                if j in pivot and pivot[j] in no and not keep[j]:
                    continue
                claims = pool.get(j, [])+([pivot[j]] if j in pivot and keep[j] else [])
                if j == 9 and default == 511:
                    claims = [511]
                for x in claims:
                    if any(x & a == x for a in yes):
                        continue
                    if node != x and not (node in no and node.bit_count() == j):
                        raise ValueError(("unprotected", ticket, j, x, node, yes, no))
        walk(tree, [], [])


def replay():
    for k in range(4, 39):
        p, _ = parameters(k)
        if upper(k) != p:
            raise ValueError("reference mismatch")
        if k <= 5:
            audit_small(k)
        else:
            band(k)
        print(k, p, flush=True)


if __name__ == "__main__":
    replay()
