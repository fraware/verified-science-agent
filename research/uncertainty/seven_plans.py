"""Exact seven-label lotteries and replay. No optimizer or floating point."""
import json
from collections import defaultdict
from fractions import Fraction
from functools import cache
from itertools import combinations, permutations
from math import lcm
from pathlib import Path

U = 127
LAYERS = tuple(tuple(a for a in range(128) if a.bit_count() == j) for j in range(8))
DOWN = tuple(sum(1 << x for x in range(128) if x & a == x) for a in range(128))
EDGES = tuple(combinations(range(7), 2))


def members(bits):
    while bits:
        low = bits & -bits
        yield low.bit_length() - 1
        bits -= low


def plans():
    """Group integer-mask programs by effective rank and query cap."""
    data = json.loads(Path(__file__).with_suffix(".json").read_text())
    groups = defaultdict(list)
    for r, k, w, t, flags, pivots, layers in data:
        assert len(layers) == 8 and len(pivots) == 4
        assert all(len(set(xs)) == len(xs) and set(xs) <= set(LAYERS[j])
                   for j, xs in enumerate(layers))
        pools = tuple(sum(1 << x for x in xs) for xs in layers)
        groups[r, k].append((Fraction(w), (r, k, t, flags, tuple(pivots), pools)))
    return groups


def edge(i, j):
    return U ^ (1 << i) ^ (1 << j)


def schedule(k, pivot):
    """Orient the omitted pair first/last and test successive incident stars."""
    a, b = members(U ^ pivot)
    order = [a, *members(pivot), b]
    d = k - 2
    stars = []
    for i in range(d):
        x = order[i]
        choices = [edge(x, y) for y in order[i+1:] if edge(x, y) != pivot]
        stars.append((U ^ (1 << x), choices[:d-i]))
    return stars, edge(order[5], order[6])


def interpret(plan, oracle=None):
    """Run one seed, or maximize calls over both replies at every node.

    The proof traversal erases incumbents since they only affect leaf labels.
    """
    r, k, t, flags, roots, pools = plan
    audit = oracle is None
    calls = 0

    def keep(j):
        return bool(flags & (1 << j))

    def ask(x, yes, no):
        nonlocal calls
        if audit:
            return 1 + max(yes(), no())
        calls += 1
        return yes() if oracle(x) else no()

    def scan(j, clear, guess, fallback):
        return visit(j, clear, guess, None if audit else fallback)

    @cache
    def visit(j, clear, guess, fallback):
        if j < 0:
            return 0 if audit else fallback
        live = pools[j] & ~clear
        if live.bit_count() <= guess:
            out = next(members(live)) if live else fallback
            return scan(j-1, clear, False, out)
        lower = pools[j-1] & ~clear if j else 0
        x = max(members(live), key=lambda a: (DOWN[a] & lower).bit_count())
        return ask(x, lambda: scan(j, clear | DOWN[x], guess, fallback),
                   lambda: scan(j-1, clear, False, x))

    def graph(clear):
        if k < 8:
            stars, terminal = schedule(k, roots[1])
        else:
            stars = [(U ^ (1 << i), None) for i in range(6)]
            terminal = None

        def step(i, passed):
            if i == len(stars):
                # For six passed stars every 5-panel has passed by heredity.
                return scan(4, passed, False, None if keep(8) else terminal)
            star, subset = stars[i]
            if subset is None:
                subset = [a for a in LAYERS[5] if a & star == a and not passed >> a & 1]

            def locate(rest, known):
                if len(rest) <= 1:
                    return scan(4, known, False, rest[0] if rest else None)
                if k < 8:
                    x = rest[0]
                else:
                    x = max(rest, key=lambda a: (DOWN[a] & pools[4] & ~known).bit_count())
                return ask(x, lambda: locate([a for a in rest if a != x], known | DOWN[x]),
                           lambda: scan(4, known, False, x))

            return ask(star, lambda: step(i+1, passed | DOWN[star]),
                       lambda: locate(subset, passed))
        return step(0, clear)

    def start(j, clear):
        if j > t:
            if r == 4 and t == 5:
                return graph(clear)
            extra = t < 7 and keep(t+1)
            return scan(t, clear, not (extra or keep(8)), roots[t-3] if extra else None)
        x = roots[j-4]

        def fail():
            if j == 4 and k == 4 and not keep(3):
                return ask(7, lambda: scan(3, DOWN[7], not keep(4), x),
                           lambda: scan(2, 0, True, None))
            return scan(j-1, clear, not keep(j), x)

        return ask(x, lambda: start(j+1, clear | DOWN[x]), fail)

    result = start(4, 0)
    visit.cache_clear()
    return result if audit else (result, calls)


def run(group, oracle, rng):
    """Use a uniform integer ticket and a uniform shuffle from the caller."""
    den = lcm(*(w.denominator for w, _ in group))
    ticket = rng.randrange(den)
    perm = list(range(7))
    rng.shuffle(perm)

    def rename(x):
        return None if x is None else sum(1 << perm[i] for i in members(x))

    for weight, plan in group:
        ticket -= int(weight * den)
        if ticket < 0:
            out, count = interpret(plan, lambda x: oracle(rename(x)))
            return rename(out), count
    raise ValueError("incomplete lottery")


def representatives():
    """One graph per orbit under adjacent label swaps, including the empty graph."""
    swaps = []
    for i in range(6):
        order = list(range(7))
        order[i], order[i+1] = order[i+1], order[i]
        images = [1 << EDGES.index(tuple(sorted((order[a], order[b])))) for a, b in EDGES]
        swaps.append(([sum(images[j] for j in members(x)) for x in range(1024)],
                      [sum(images[j+10] for j in members(x)) for x in range(2048)]))
    seen = bytearray(1 << 21)
    for x in range(len(seen)):
        if seen[x]:
            continue
        yield x
        stack = [x]
        seen[x] = 1
        while stack:
            a = stack.pop()
            for left, right in swaps:
                b = left[a & 1023] | right[a >> 10]
                if not seen[b]:
                    seen[b] = 1
                    stack.append(b)


def graph_check(groups, targets):
    """At minimum size five, a six-set fails exactly on an incident edge.

    Each bit position is one labeling. Keep the correlations between the
    first failing star, the pivot, and all selected edges.
    """
    images = []
    for perm in permutations(range(7)):
        images.append([edge(perm[a], perm[b]) for a, b in EDGES])
    total = len(images)
    lookup = [{x: 0 for x in LAYERS[5]} for _ in EDGES]
    for i, row in enumerate(images):
        for h, x in enumerate(row):
            lookup[h][x] |= 1 << i
    pivot = edge(0, 6)
    tests = {}
    for k in range(4, 8):
        group = groups[4, k]
        keep = sum(w for w, p in group if p[3] >> 5 & 1)
        test = sum(w for w, p in group if p[2] == 5)
        guess = sum(w for w, p in group if p[2] == 5 and not p[3] >> 8 & 1)
        tests[k] = keep, test, guess, schedule(k, pivot)
    count = 0
    for g in representatives():
        count += 1
        if not g:
            continue
        # Union the permutations mapping a tied edge to each local position.
        masks = {x: 0 for x in LAYERS[5]}
        for h in members(g):
            for x, bits in lookup[h].items():
                masks[x] |= bits
        for k, (keep, test, guess, (stars, end)) in tests.items():
            active = ((1 << total) - 1) ^ masks[pivot]
            mass = keep * masks[pivot].bit_count()
            for star, choices in stars:
                hit = fail = 0
                for x in choices:
                    hit |= masks[x]
                for x in masks:
                    if x & star == x:
                        fail |= masks[x]
                mass += test * (active & hit).bit_count()
                active &= ~fail
            mass += guess * (active & masks[end]).bit_count()
            assert mass >= targets[4, k] * total, (k, g, mass / total)
    assert count == 1044


@cache
def pairs(j, pivot):
    buckets = defaultdict(list)
    for x, y in combinations((a for a in LAYERS[j] if a != pivot), 2):
        key = (*sorted(((x & pivot).bit_count(), (y & pivot).bit_count())),
               (x & y).bit_count(), (x & y & pivot).bit_count())
        buckets[key].append((1 << x) | (1 << y))
    return buckets


def coverage(group, target):
    """Layer scores sufficient for every multiplicity of the optimum."""
    mass = defaultdict(Fraction)
    for weight, plan in group:
        r, k, t, flags, roots, pools = plan
        assert weight > 0 and 4 <= t <= r+1
        assert all(x in LAYERS[j] and not pools[j] >> x & 1
                   for j, x in enumerate(roots, 4))
        assert not any(pools[t+1:]) and 0 <= flags < 512
        assert not flags & 7
        graph = r == 4 and t == 5
        if graph:
            assert not pools[5] and not flags & 192 and (k < 8 or flags >> 8)
        else:
            assert (flags >> (t+1)).bit_count() <= 1
            assert not any(flags >> j & 1 for j in range(t+2, 8))
        special = k == 4 and not flags >> 3 & 1
        if special:
            assert roots[0] == 15 and not pools[3] >> 7 & 1
            assert all(x & 15 == x for x in members(pools[3]))
        assert interpret(plan) <= k
        mass[8] += weight * (flags >> 8)
        for j in range(r+2):
            c = pools[j].bit_count()
            size = len(LAYERS[j])
            if j < 4:
                mass[j] += weight * Fraction(c, size)
                if j == 3 and k == 4 and not special:
                    for key, bucket in pairs(3, -1).items():
                        mass[j, key] += weight * Fraction(sum(bool(a & pools[j]) for a in bucket),
                                                          len(bucket))
                continue
            b = (flags >> j) & 1
            mass[j, "pivot"] += weight * b
            if j == 5 and r == 4:
                if k >= 8:
                    mass[j] += weight * Fraction(b + 20*graph, 21)
                    mass[j, "outside"] += weight * graph
                continue
            mass[j] += weight * Fraction(c+b, size)
            for key, bucket in pairs(j, roots[j-4]).items():
                mass[j, key] += weight * Fraction(sum(bool(a & pools[j]) for a in bucket),
                                                  len(bucket))
    assert sum(w for w, _ in group) == 1
    assert min(mass.values()) >= target, (r, k, min(mass.items(), key=lambda a: a[1]), target)


def edge_upper(k):
    """Integer upper bound for rank four. A star means a subset of a star.

    The relaxation may keep a star on the no branch and the entire graph
    on the yes branch. It never undercounts a realizable split.
    """
    price = 1 + (k-2)*(k-1)//2

    @cache
    def best(depth, counts, graph, threshold, feasible):
        if not (any(counts) or threshold):
            if graph == 2:
                return min(21+feasible, 1+depth*(depth+1)//2)
            if graph == 1:
                return min(6, depth+1)
            return feasible
        result = max(price * int(any(counts)), int(bool(graph)) + (price-1)*threshold,
                     feasible)
        if not depth:
            return result
        for j, count in enumerate(counts):
            for hit in range(min(count, 1)+1):
                fail = counts[:j] + (hit,) + (0,)*(2-j)
                passed = (0,)*j + (count-hit,) + counts[j+1:]
                result = max(result, best(depth-1, fail, 0, 0, 0)
                             + best(depth-1, passed, graph, threshold, feasible))
        # A query of size 5 or 6 cuts off a star or a single edge.
        # The full set sends every edge to the failing branch.
        for left, right in ((int(bool(graph)), graph), (graph, 0)):
            result = max(result, best(depth-1, counts, left, threshold, 0)
                         + best(depth-1, (0, 0, 0), right, 0, feasible))
        return result

    pairs_count = 21 if k == 4 else 0
    value = best(k, (pairs_count, 35, 35), 2, 1, 1)
    best.cache_clear()
    return Fraction(value, (71+pairs_count)*price + 21)


def expected_seed():
    """Complement the 26 omitted panels by individual zero-query guesses."""
    pools = (1, 18446744078004584726, 79229376568279087382969849448,
             20441202086944157826906998728832, 1339945349719131342573737030711246848,
             29785134324701140873580755742944657408, 138906921747567057389394271844232593408, 0)
    roots = (15, 31, 63, 127)
    return 6, 23, 7, 496, roots, pools


def audit():
    if not __debug__:
        raise RuntimeError("run without -O")
    groups = plans()
    targets = {(r, k): Fraction(q) for r, k, q, _ in
               json.loads(Path(__file__).with_name("seven_prices.json").read_text())}
    for k, expected in enumerate(("40/389", "5/37", "66/401", "224/1157"), 4):
        targets[4, k] = edge_upper(k)
        assert targets[4, k] == Fraction(expected)
    assert set(groups) == {(r, k) for r in range(4, 7) for k in range(4, 34)}
    for key, group in groups.items():
        coverage(group, targets[key])
    graph_check(groups, targets)
    seed = expected_seed()
    assert interpret(seed) == 23
    for j, pool in enumerate(seed[-1]):
        full = sum(1 << x for x in LAYERS[j])
        covered = pool | (1 << seed[4][j-4] if j >= 4 else 0)
        assert not covered & ~full
        assert (full ^ covered).bit_count() == (13 if j in (3, 4) else 0)
    print(len(groups), "fixed budgets and one expected-cost seed checked")


if __name__ == "__main__":
    audit()
