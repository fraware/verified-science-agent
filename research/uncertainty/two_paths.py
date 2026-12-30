"""Finite checks for the odd-middle argument. No LP or external solver."""

from functools import lru_cache
from itertools import combinations


def dual(d):
    """Price all trees on the two references and the disjoint-answer worlds.

    Use a lower and an upper threshold reference. Each reference incurs one
    unit per visit to an internal vertex, even if its answer earns no reward.
    Identical truth tables are merged. With no remaining fees, querying the
    full truth table earns all remaining rewards.
    """
    if d not in (1, 2):
        raise ValueError("exhaustive pricing is limited to 3 and 5 labels")
    n = 2 * d + 1
    panels = range(1 << n)
    g, h = (sum(1 << a for a in panels if a.bit_count() <= j) for j in (d, d + 1))
    worlds = [g, h, 0, (1 << len(panels)) - 1]
    worlds.extend(
        t ^ (1 << a) for t, j in [(g, d), (h, d + 1)] for a in panels if a.bit_count() == j
    )
    if len(set(worlds)) != len(worlds):
        raise ValueError("duplicate worlds")
    splits = {sum(1 << i for i, t in enumerate(worlds) if t >> a & 1) for a in panels}

    @lru_cache(None)
    def value(s):
        fee = (s & 3).bit_count()
        if fee == 0:
            return s.bit_count()
        best = int(s > 1)  # a leaf earns at most one, g is unpriced
        for q in splits:
            yes = q & s
            if yes and yes != s:
                best = max(best, value(yes) + value(s ^ yes) - fee)
        return best

    return value((1 << len(worlds)) - 1)


def gap(d):
    """Exhaust proper upper shadows of nonempty lower families."""
    if d not in (1, 2):
        raise ValueError("exponential in middle-layer width")
    labels = range(2 * d + 1)
    upper = list(map(set, combinations(labels, d + 1)))
    masks = [
        sum(1 << i for i, b in enumerate(upper) if set(a) < b) for a in combinations(labels, d)
    ]
    least = len(upper)
    for family in range(1, 1 << len(masks)):
        cover = 0
        for i, mask in enumerate(masks):
            if family >> i & 1:
                cover |= mask
        if cover.bit_count() < len(upper):
            least = min(least, cover.bit_count() - family.bit_count())
    return least


if __name__ == "__main__":
    for j in (1, 2):
        print(2 * j + 1, dual(j), gap(j))
