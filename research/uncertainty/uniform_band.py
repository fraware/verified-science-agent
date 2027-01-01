"""Denominator-sized lotteries in the linear part of the odd middle band.

The builder is heuristic. The independent acceptance test checks depth on both
replies and panel incidence, with a common sacrificed pivot to handle ties.
Use fixed labels, without the permutation step of Band.run.
"""
from fractions import Fraction
from math import gcd
from pathlib import Path
from random import Random
from runpy import run_path

_band = run_path(str(Path(__file__).with_name("band.py")))
Band, elements, family = (_band[key] for key in ("Band", "elements", "family"))


def ticket(game, short, x, selected, rng):
    """Choose pivots, separating paid pivots from ordinary scan pools."""
    d, n = game.d, game.n
    last = d+1 if short else n
    keep = [int(not short and j > d) for j in range(n+2)]
    roots = [rng.choice(layer) for layer in game.layer]
    roots[d+1] = x if short else rng.choice(list(elements(selected[d+1])))
    pools = selected.copy()
    if not short:
        for j in range(d+1, n+1):
            pools[j] ^= 1 << roots[j]
    return (None, last, keep, list(map(int.bit_count, pools))), (roots, pools)


def build(game, k):
    d, width = game.d, game.width
    if not game.outer+2 <= k < width:
        raise ValueError("outside the two-mode range")
    rng = Random(8920)
    b = width+1-k
    step = gcd(k, width+1)
    size, count = (width+1)//step, b//step
    x = rng.choice(game.layer[d+1])
    selected = [[family(layer) if j <= d+1 or i >= count else 0
                 for j, layer in enumerate(game.layer)] for i in range(size)]
    for j in (d, d+1):
        layer = [y for y in game.layer[j] if j == d or y != x]
        rng.shuffle(layer)
        circle = layer*count
        for i, pools in enumerate(selected):
            length = b if i >= count else b-(j-d+1)
            pools[j] ^= family(circle[:length])
            circle = circle[length:]
            if i < count and j > d:
                pools[j] ^= 1 << x
        if circle:
            raise ArithmeticError("unused omissions")

    def fit(i, pools):
        for _ in range(10):
            plan = ticket(game, i < count, x, pools, rng)
            if game.depth(*plan) <= k:
                return plan
        return None

    plans = [fit(i, pools) for i, pools in enumerate(selected)]
    # Exchange equal-rank panels without changing any column totals.
    rng = Random(8920)
    for i in range(size):
        if plans[i] is not None:
            continue
        for _ in range(1500):
            j = rng.randrange(size)
            level = rng.choice([d, d+1])
            a, z = selected[i].copy(), selected[j].copy()
            u = list(elements(a[level] & ~z[level] & ~(1 << x)))
            v = list(elements(z[level] & ~a[level] & ~(1 << x)))
            if not u or not v:
                continue
            swap = (1 << rng.choice(u)) | (1 << rng.choice(v))
            a[level] ^= swap
            z[level] ^= swap
            left = fit(i, a)
            if left is None:
                continue
            right = fit(j, z)
            if right is not None:
                selected[i], selected[j] = a, z
                plans[i], plans[j] = left, right
                break
        else:
            raise ValueError("depth repair failed")
    verify(game, k, plans)
    return plans


def edge(game):
    """At k=W separate the two sacrifices between the first two tickets."""
    d, n = game.d, game.n
    x, y = game.layer[d+1][0], game.layer[d+2][0]
    plans = []
    rng = Random(31)
    for i in range(game.width+1):
        for _ in range(50):
            roots = [rng.choice(layer) for layer in game.layer]
            roots[d+1], roots[d+2] = x, y
            last = d+1 if i == 1 else n
            keep = [int(d < j <= last+1 and (i != 0 or j > d+2)) for j in range(n+2)]
            pools = [family(layer) if j <= last else 0 for j, layer in enumerate(game.layer)]
            for j in range(d+1, last+1):
                pools[j] ^= 1 << roots[j]
            if i:
                pools[d] ^= 1 << game.layer[d][i-1]
            if i >= 2:
                pools[d+1] ^= 1 << game.layer[d+1][i-1]
            row = (None, last, keep, list(map(int.bit_count, pools)))
            if game.depth(row, (roots, pools)) <= game.width:
                plans.append((row, (roots, pools)))
                break
        else:
            raise ValueError(f"edge search failed at {i}")
    verify(game, game.width, plans)
    return plans


def verify(game, k, plans):
    """Check all ranks, separating the one possible discarded pivot per rank."""
    d, n = game.d, game.n
    p = Fraction(k, game.width+1)
    if not game.outer+2 <= k <= game.width or len(plans) != p.denominator:
        raise ValueError("wrong budget or ticket count")
    sacrificed = [set() for _ in game.layer]
    retained = []
    feasible = 0
    for row, plan in plans:
        _, last, keep, counts = row
        roots, pools = plan
        if len(roots) != n+1 or len(pools) != n+1 or last not in (d+1, n):
            raise ValueError("invalid shape")
        if (len(keep) != n+2 or any(v not in (0, 1) for v in keep)
                or any(keep[:d+1]) or any(keep[last+2:])):
            raise ValueError("invalid retention flags")
        if counts != list(map(int.bit_count, pools)):
            raise ValueError("invalid pool counts")
        feasible += keep[n+1]
        good = 0
        for j, layer in enumerate(game.layer):
            if (roots[j] not in layer or pools[j] & ~family(layer)
                    or (j > last and pools[j])
                    or (j > d and pools[j] & (1 << roots[j]))):
                raise ValueError("invalid pool or pivot")
            if d < j <= last and not keep[j]:
                sacrificed[j].add(roots[j])
            good |= pools[j] | (keep[j] << roots[j])
        if game.depth(row, plan) > k:
            raise ValueError("depth exceeded")
        retained.append(good)
    if feasible < p.numerator or any(len(xs) > 1 for xs in sacrificed):
        raise ValueError("feasibility or common pivot failure")
    for y in range(1 << n):
        if sum((a >> y) & 1 for a in retained) < p.numerator:
            raise ValueError("insufficient coverage")


if __name__ == "__main__":
    game = Band(3)
    for budget in range(23, 36):
        deck = edge(game) if budget == game.width else build(game, budget)
        print(budget, len(deck))
