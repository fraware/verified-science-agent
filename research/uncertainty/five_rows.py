"""Sandwich the five-row game between two integer-only finite games.

The two families need not coincide. See formal/Middle.md for the geometric
proof. Rows are indexed by bits 0..4, and 0 as an output means feasible.
Python 3.10+. Run standalone, as the adversarial search is memory intensive.
"""

from functools import lru_cache
from itertools import combinations, permutations, product


def forms(n):
    for gaps in product(range(2), repeat=n - 1):
        x = [sum(gaps[:i]) for i in range(n)]
        for rest in product([-1, 1], repeat=n - 1):
            c = (1,) + rest
            pairs = [(i, j) for i, j in combinations(range(n), 2) if x[i] == x[j] and c[i] != c[j]]
            triples = [
                (i, j, k)
                for i, j, k in combinations(range(n), 3)
                if x[i] < x[j] < x[k] and c[i] == c[k] != c[j]
            ]
            yield x, c, pairs, triples


def catalogue(n):
    necessary = set()
    concrete = set()
    for k in range(n + 1):
        loops = tuple(1 << j for j in range(k, n))
        if k == 0:
            concrete.add(loops)
            necessary.add(loops)
            continue
        for x, _c, p, t in forms(k):
            pairs = [(1 << i) + (1 << j) for i, j in p]
            triples = [(1 << i) + (1 << j) + (1 << z) for i, j, z in t]
            all_edges = pairs + triples
            for r in range(len(all_edges) + 1):
                for sub in combinations(all_edges, r):
                    necessary.add(tuple(sorted(loops + sub)))
            for b in product((-1, 0, 1), repeat=k):
                edges = [a for a, (i, j) in zip(pairs, p, strict=True) if b[i] + b[j] < 0]
                edges.extend(
                    a
                    for a, (i, j, z) in zip(triples, t, strict=True)
                    if (x[z] - x[j]) * b[i] + (x[z] - x[i]) * b[j] + (x[j] - x[i]) * b[z] < 0
                )
                concrete.add(tuple(sorted(loops + tuple(edges))))
    return concrete, necessary


def relabel(reps):
    result = set()
    for perm in permutations(range(5)):
        table = [sum(1 << perm[j] for j in range(5) if a >> j & 1) for a in range(32)]
        result.update(tuple(sorted(table[a] for a in edges)) for edges in reps)
    return result


def two_supports(max_size):
    panels = [a for a in range(1, 32) if a.bit_count() <= max_size]
    return {(a,) for a in panels} | {(a, b) for a, b in combinations(panels, 2) if a & b != a}


def feasible(worlds, depth):
    """Minimax with memoized bitsets. The query ordering only affects speed."""
    qs = [0] * 32
    answers = [0] * 32
    forced = [0] * 32
    for i, edges in enumerate(sorted(worlds)):
        for q in range(32):
            if any(q & a == a for a in edges):
                qs[q] |= 1 << i
        minimum = min(map(int.bit_count, edges), default=0)
        wins = [a for a in edges if a.bit_count() == minimum] or [0]
        for a in wins:
            answers[a] |= 1 << i
        if len(wins) == 1:
            forced[wins[0]] |= 1 << i

    @lru_cache(None)
    def win(s, k):
        if any(s & a == s for a in answers):
            return True
        if not k or sum(bool(a & s) for a in forced) > 1 << k:
            return False
        for _, a, b in sorted(
            (abs(s.bit_count() - 2 * y.bit_count()), y, s ^ y) for q in qs if 0 < (y := q & s) < s
        ):
            if a.bit_count() < b.bit_count():
                a, b = b, a
            if win(a, k - 1) and win(b, k - 1):
                return True
        return False

    result = win((1 << len(worlds)) - 1, depth)
    win.cache_clear()
    return result


def families():
    low, high = map(relabel, catalogue(5))
    return low, high, low | two_supports(4), high | two_supports(5)


def audit():
    """Prove both inequalities by testing the two adjacent integer budgets."""
    planar, plane_cover, spatial, universal = families()
    for lower, upper, depth in [(planar, plane_cover, 8), (spatial, universal, 9)]:
        if not lower <= upper or feasible(lower, depth - 1) or not feasible(upper, depth):
            raise ArithmeticError("unclosed five-label game")
        print(len(lower), len(upper), depth, flush=True)


if __name__ == "__main__":
    audit()
