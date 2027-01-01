"""Replay both sides of the three- and five-label fixed-depth certificates.

Run beside odd_rebuild.py. Standard library only. Each sampled tree is
conjugated by a uniform label permutation. No floating point or solver.
"""

import json
from fractions import Fraction
from functools import cache
from itertools import permutations
from math import lcm
from pathlib import Path

from odd_rebuild import ideals, layer


def upper(n, rank, k, weight):
    """Price all deterministic trees on explicit weighted truth tables."""
    assert len(weight) == 2 * n + 2 and min(weight) >= 0
    tables = {}

    def add(table, mass):
        if mass:
            tables[table] = tables.get(table, 0) + mass

    full = (1 << (1 << n)) - 1
    for j in range(n + 1):
        base = sum(1 << x for x in range(1 << n) if x.bit_count() <= j)
        add(base, weight[n + 1 + j])
        for x in range(1 << n):
            if x.bit_count() == j:
                add(base ^ (1 << x), weight[j])
    assert full in ideals(n)
    assert set(tables) <= set(ideals(n))
    if rank == n - 2:
        assert full >> 1 not in tables
    else:
        assert rank >= n - 1
    splits = {sum(1 << i for i, t in enumerate(tables) if t >> x & 1)
              for x in range(1 << n)}
    correct = {}
    for i, t in enumerate(tables):
        for a in answers(t, n):
            correct[a] = correct.get(a, 0) | (1 << i)

    @cache
    def mass(bits):
        return sum(w for i, w in enumerate(tables.values()) if bits >> i & 1)

    @cache
    def best(state, depth):
        score = max(mass(state & ok) for ok in correct.values())
        if depth and score < mass(state):
            for split in splits:
                part = state & split
                if part and part != state:
                    score = max(score, best(part, depth - 1) + best(state ^ part, depth - 1))
        return score

    result = Fraction(best((1 << len(tables)) - 1, k), sum(tables.values()))
    all_bits = (1 << len(tables)) - 1
    # The reference distributions are invariant under label permutations.
    roots = set()
    for j in range(n + 1):
        split = sum(1 << i for i, t in enumerate(tables) if t >> ((1 << j) - 1) & 1)
        if best(split, k - 1) + best(all_bits ^ split, k - 1) == result * sum(tables.values()):
            roots.add(j)
    best.cache_clear()
    return result, roots


def answers(table, n):
    bad = [x for x in range(1 << n) if not table >> x & 1]
    least = min((x.bit_count() for x in bad), default=n + 1)
    return {x for x in bad if x.bit_count() == least} or {None}


def check_tree(tree, n, k):
    if isinstance(tree, list):
        assert len(tree) == 3 and k > 0
        test, yes, no = tree
        assert type(test) is int and 0 <= test < 1 << n
        check_tree(yes, n, k - 1)
        check_tree(no, n, k - 1)
    else:
        assert tree is None or type(tree) is int and 0 <= tree < 1 << n


def play(tree, passes):
    while isinstance(tree, list):
        test, yes, no = tree
        tree = yes if passes(test) else no
    return tree


def draw(spec, n, rng):
    """Sample exactly via integer tickets and relabel queries and answers."""
    scale = lcm(*(b for _, b, _ in spec))
    pick = rng.randrange(scale)
    for a, b, tree in spec:
        pick -= a * (scale // b)
        if pick < 0:
            break
    else:
        raise ValueError("invalid ticket weights")
    perm = rng.sample(range(n), n)

    def move(x):
        if isinstance(x, list):
            return [move(y) for y in x]
        return None if x is None else sum(1 << perm[i] for i in range(n) if x >> i & 1)

    return move(tree)


@cache
def orbits(n):
    maps = [[sum(1 << p[i] for i in range(n) if x >> i & 1)
             for x in range(1 << n)] for p in permutations(range(n))]
    remaining = set(ideals(n))
    groups = []
    while remaining:
        t = min(remaining)
        orbit = {sum(1 << p[x] for x in range(1 << n) if t >> x & 1) for p in maps}
        assert orbit <= remaining
        remaining.difference_update(orbit)
        groups.append(orbit)
    return groups


def lower(n, rank, k, spec):
    scale = lcm(*(b for _, b, _ in spec))
    for a, b, tree in spec:
        assert a > 0 and b > 0
        check_tree(tree, n, k)
    seeds = [(a * (scale // b), tree) for a, b, tree in spec]
    assert sum(w for w, _ in seeds) == scale
    worst = Fraction(1)
    for group in orbits(n):
        if rank == n - 2 and (1 << ((1 << n) - 1)) - 1 in group:
            assert len(group) == 1
            continue
        hits = 0
        for t in group:
            ok = answers(t, n)

            def passes(x, table=t):
                return table >> x & 1

            hits += sum(w for w, tree in seeds if play(tree, passes) in ok)
        worst = min(worst, Fraction(hits, scale * len(group)))
    return worst


def seven_with_guesses(passes):
    """Seven paid queries or one of eight free guesses in the expected design."""
    passed = []
    calls = 0

    def ask(t):
        nonlocal calls
        calls += 1
        if passes(t):
            passed.append(t)
            return True
        return False

    if not ask(7):
        level, answer = 2, 7
    elif not ask(30):
        level, answer = 3, 30
    elif not ask(31):
        level, answer = 4, 31
    else:
        return None, calls
    while level >= 0:
        for t in layer(5, level):
            if t in GUESSES or any(t & b == t for b in passed):
                continue
            if calls == 7:
                raise ArithmeticError("depth limit exceeded")
            if not ask(t):
                answer = t
                break
        else:
            break
        level -= 1
    return answer, calls


GUESSES = {3, 9, 17, 10, 11, 19, 13, 21}


def audit():
    if not __debug__:
        raise RuntimeError("run without -O")
    data = json.loads(Path(__file__).with_name("fixed_trees.json").read_text())
    expected = {(3, 2, 2), (3, 2, 3)} | {(5, r, k) for r in (3, 4) for k in range(2, 10)}
    assert len(data) == len(expected)
    assert len(ideals(3)) == 20 and len(ideals(5)) == 7581
    for table in ideals(5):
        a, calls = seven_with_guesses(lambda x, t=table: bool(t >> x & 1))
        assert calls <= 7 and answers(table, 5) & (GUESSES | {a})
    for item in data:
        n, r, k = item["n"], item["r"], item["k"]
        expected.remove((n, r, k))
        lo = lower(n, r, k, item["trees"])
        hi, roots = upper(n, r, k, item["weights"])
        assert lo == hi, (n, r, k, lo, hi)
        seen = {tree[0].bit_count() for _, _, tree in item["trees"]}
        if (n, r, k) == (5, 3, 2):
            # An additional balanced quartet schedule with a singleton root.
            ranks = ([(2, 2, 4, 4)] * 5 + [(2, 2, 4, 6)] * 4 + [(0, 1, 3, 3)]
                     + [(0, 2, 3, 3)] * 3 + [(1, 2, 3, 3)] * 13 + [(1, 2, 3, 4)] * 6)
            from two_query import forms

            rows = [forms(5, row) for row in ranks]
            assert len(rows) == 32
            assert [sum(row.count(i) for row in ranks) for i in range(7)] == [4, 20, 40, 40, 20, 0, 4]
            seen.update(row[0].bit_count() for row in rows)
        assert seen == roots, (n, r, k, seen, roots)
        print(n, r, k, lo, sorted(roots))


if __name__ == "__main__":
    audit()
