"""Two-query designs and independent shadow certificates. Standard library only."""

from collections import Counter
from itertools import combinations
from math import comb
from random import Random


def design(n, rank):
    """Four copies per output. Each row represents a whole permutation orbit."""
    d = n // 2
    if n != 2 * d + 1 or d < 2 or rank < d + 1:
        raise ValueError("use odd n >= 5 and rank >= (n+1)/2")
    counts = [comb(n, j) for j in range(min(n, rank + 1) + 1)]
    size = sum(counts) + 1
    low = [j for j, c in enumerate(counts) for _ in range(4 * c)] + [n + 1] * 4
    expected = Counter(low)
    rows = []
    # If the first quartile reaches d, reserve pairs of adjacent d-panels.
    extra = max(0, size - 4 * sum(counts[:d]))
    for _ in range(extra):
        c = low.pop()
        b = d + 2
        low.remove(b)
        assert c >= b
        rows.append((d, d, b, c))
    if extra:
        cut = size - extra
        del low[cut:cut + 2 * extra]
    length = size - extra
    rows.extend(zip(*(low[i * length:(i + 1) * length] for i in range(4)), strict=True))
    assert len(rows) == size
    assert Counter(j for row in rows for j in row) == expected
    return tuple(forms(n, row) for row in rows)


def forms(n, row):
    """Return root and four answers. Integers are bit masks, None is feasibility."""
    a, b, c, e = row
    assert a <= b <= c <= e <= n + 1 and b <= n
    x = (1 << a) - 1
    y = (1 << b) - 1
    if a == b:
        assert 0 < b < n and b + 1 < c
        y <<= 1
    root = x | y
    used = {x, y}

    def fresh(j):
        if j == n + 1:
            return None
        return next(v for t in combinations(range(n), j)
                    if (v := sum(1 << i for i in t)) not in used)

    z = fresh(c)
    assert z is not None
    used.add(z)
    last = fresh(e)
    assert last not in used
    return root, x, y, z, last


def run(plan, passes):
    """Two calls on every path. The oracle returns True for a passing panel."""
    root, a, b, c, last = plan
    if passes(root):
        return last if passes(c) else c
    return b if passes(a) else a


def sample(n, plans, rng: Random):
    """Draw a uniform row and relabel by a uniform permutation."""
    labels = rng.sample(range(n), n)

    def move(mask):
        if mask is None:
            return None
        return sum(1 << j for i, j in enumerate(labels) if mask >> i & 1)

    return tuple(map(move, rng.choice(plans)))


def shadow_certificate(d, overlap):
    """Match allowed left panels to disjoint right panels after fixing one pair."""
    if not 1 <= overlap <= d:
        raise ValueError("invalid intersection size")
    n = 2 * d + 1
    layer = [sum(1 << i for i in t) for t in combinations(range(n), d)]
    a = (1 << d) - 1
    b = a << (d - overlap)
    left = {x for x in layer if x & b}
    right = {y for y in layer if y & a}
    graph = {x: sorted(y for y in right if not x & y) for x in left}
    matched = {}

    def augment(x, visited):
        for y in graph[x]:
            if y in visited:
                continue
            visited.add(y)
            if y not in matched or augment(matched[y], visited):
                matched[y] = x
                return True
        return False

    for x in sorted(left):
        augment(x, set())
    assert len(set(matched.values())) == len(matched)
    assert all(x in left and y in right and not x & y for y, x in matched.items())
    cap = len(right) + len(left) - len(matched)
    assert cap == len(layer) - d == 1 + len(right)
    return cap

def chain_plan(n, rank, k, rng: Random):
    """Sample a chain of exactly 2**k outputs in O(n) rank and label steps.

    No table of all subsets is materialized. Raises ValueError outside the
    sufficient condition. Ranks above the ground-set size denote feasibility.
    """
    if n < 0 or rank < 0 or k < 0 or k > n + 1:
        raise ValueError("invalid instance or depth")
    slots = 1 << k
    counts = [comb(n, j) for j in range(min(n, rank + 1) + 1)]
    count = sum(counts) + 1
    if slots * max(counts) > count:
        raise ValueError("the rank blocks are too large for this schedule")
    offset = rng.randrange(count)
    labels = rng.sample(range(n), n)
    panel = 0
    row = []
    end = 0
    for j, width in enumerate(counts):
        if j:
            panel |= 1 << labels[j - 1]
        end += slots * width
        if offset < end:
            row.append(panel)
            offset += count
    if offset < slots * count:
        row.append(None)
    assert len(row) == slots
    return tuple(row)


def chain_run(row, passes):
    """Binary search on a nonempty power-of-two row, including a possible final None."""
    if not row or len(row) & (len(row) - 1):
        raise ValueError("row length must be a positive power of two")
    lo, hi = 0, len(row)
    while hi - lo > 1:
        mid = (lo + hi) // 2
        if passes(row[mid - 1]):
            lo = mid
        else:
            hi = mid
    return row[lo]
