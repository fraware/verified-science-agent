"""Independent finite reconstruction of the odd-layer bounds.

Run with Python 3.10+ and no dependencies. The hard-input dynamic program
only gives an upper bound on success. The separate exhaustive primal test
uses every five-label ideal, including feasible, empty and tied cases.
"""

from functools import cache
from itertools import combinations
from math import comb


@cache
def ideals(n):
    """Split an ideal by the last bit. Its upper slice is inside its lower."""
    if n == 0:
        return (0, 1)
    child = ideals(n - 1)
    return tuple(a | b << (1 << (n - 1)) for a in child for b in child if a & b == b)


@cache
def layer(n, size):
    return tuple(sum(1 << x for x in t) for t in combinations(range(n), size))


def hard(d):
    """All leaves score at most one. G and total failure are not scored."""
    n = 2 * d + 1
    threshold = [sum(1 << x for x in range(1 << n) if x.bit_count() <= j)
                 for j in (d, d + 1)]
    worlds = [threshold[1], (1 << (1 << n)) - 1]
    for j in (d, d + 1):
        worlds.extend(threshold[j - d] ^ (1 << x) for x in layer(n, j))
    splits = {sum(1 << i for i, t in enumerate(worlds) if t >> x & 1)
              for x in range(1 << n)}

    @cache
    def best(state, k):
        if not k or state.bit_count() < 2:
            return int(bool(state))
        result = 1
        for split in splits:
            yes = state & split
            if yes and yes != state:
                result = max(result, best(yes, k - 1) + best(state ^ yes, k - 1))
        return result

    return [best((1 << len(worlds)) - 1, k) for k in range(comb(n, d) + 2)]


def solve(table, mode):
    """Reconstruct the width-cap seeds 0..10 and the four expected-cost seeds."""
    count = 0
    passed = []

    def ask(t):
        nonlocal count
        count += 1
        if table >> t & 1:
            passed.append(t)
            return True
        return False

    x, p = 7, 15
    lower = layer(5, 2)
    upper = [t for t in layer(5, 3) if t != x]
    if mode == "low":
        return 3, 0
    if mode == "high":
        return 28, 0
    skip = None
    if not ask(x):
        j, answer = 2, x
        if mode == "short":
            skip = 3
        elif mode != "full":
            skip = lower[mode % 10]
            if mode == 10:
                answer = skip
    elif mode == 0:
        j, answer = 3, p
    elif ask(p):
        j, answer = 5, None
    else:
        j, answer = 3, p
        if mode == "short":
            skip = 28
        elif mode != "full":
            skip = upper[(mode - 2) % 9]
            if mode == 1:
                answer = skip
    while j >= 0:
        for t in layer(5, j):
            if t == skip or any(t & b == t for b in passed):
                continue
            if not ask(t):
                answer = t
                break
        else:
            break
        j -= 1
    return answer, count


def audit():
    for d in (1, 2):
        w = comb(2 * d + 1, d)
        curve = hard(d)
        assert curve == [1] + [2 * k for k in range(1, w + 2)], curve
        print("hard input scores", 2 * d + 1, curve)
    assert len(ideals(5)) == 7581
    worst, depth, peak = 11, 0, {}
    for table in ideals(5):
        bad = [t for t in range(32) if not table >> t & 1]
        optimum = min(map(int.bit_count, bad), default=6)
        accept = {t for t in bad if t.bit_count() == optimum} or {None}
        hits = 0
        for seed in range(11):
            a, q = solve(table, seed)
            hits += a in accept
            depth = max(depth, q)
        worst = min(worst, hits)
        assert hits >= 10 and depth <= 10, (table, hits, depth)
        full, reduced, low, high = (solve(table, m) for m in ("full", "short", "low", "high"))
        assert full[0] in accept and full[1] <= 11 and reduced[1] <= 10
        assert {reduced[0], low[0], high[0]} & accept
        for a, b in ((1, 3), (2, 5), (1, 2), (2, 3), (1, 1)):
            total = (3 * a - b) * full[1] + (b - a) * reduced[1]
            peak[a, b] = max(peak.get((a, b), 0), total)
    assert (worst, depth) == (10, 10)
    assert all(v == 23 * a - b for (a, b), v in peak.items())
    print("ideals", len(ideals(5)), "minimum successes", worst, "max depth", depth)
    print("maximum aggregate cost on 2b tickets", peak)


if __name__ == "__main__":
    audit()
