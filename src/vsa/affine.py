"""Primal and supporting-line certificates for a shared-weight comparison.

The optimization uses exact fractions. For the relaxed comparison each task may
mix runs. Both extrema remain attainable with one run per active task.
"""

from fractions import Fraction as F
from itertools import combinations


def interval(text):
    half = F(1, 2 * 10 ** len(text.partition(".")[2]))
    return F(text) - half, F(text) + half


def endpoint(points, left, right, direction):
    """Minimize direction*y. Orient the upper certificate by negating y."""
    sign = direction
    atoms = [(x, sign * y, name, task) for x, y, name, task in points]

    def candidates():
        for i, (x, y, _, _) in enumerate(atoms):
            if left <= x <= right:
                yield y, x, [(i, F(1))]
        for i, j in combinations(range(len(atoms)), 2):
            a, b = atoms[i][:2]
            c, d = atoms[j][:2]
            for x in (left, right):
                if min(a, c) < x < max(a, c):
                    t = (x - a) / (c - a)
                    yield b + t * (d - b), x, [(i, 1 - t), (j, t)]

    y, x, weights = min(candidates())
    # Choose the supporting slope nearest zero, including vertical-hull cases.
    slopes = [((v - y) / (u - x), u < x) for u, v, _, _ in atoms if u != x]
    m = max([F(0)] + [v for v, is_left in slopes if is_left])
    m = min([m] + [v for v, is_left in slopes if not is_left])
    b = y - m * x
    if any(v < m * u + b for u, v, _, _ in atoms) or min(m * left + b, m * right + b) != y:
        raise ArithmeticError("Invalid supporting line")
    return dict(
        reference=str(x),
        value=str(sign * y),
        slope=str(sign * m),
        intercept=str(sign * b),
        weights=[dict(run=atoms[i][2], task=atoms[i][3], weight=str(w)) for i, w in weights],
    )


def certificates(panel):
    """Return exact feasibility results for each fixed model and their convex relaxation."""
    from vsa.baselines import aggregate

    aggregate(panel)  # Apply the same strict shape, size and decimal validation.
    runs = panel["runs"]
    ref = panel["reference"]
    base = runs[ref]
    left, right = interval(panel["printed_reference"])
    lo, hi = interval(panel["printed_candidate"])

    def solve(names):
        points = [(F(base[t]), F(runs[n][t]), n, t) for t in sorted(base) for n in names]
        xs = [p[0] for p in points]
        if max(xs) < left or min(xs) > right:
            return dict(feasible=False, reference_hull=[str(min(xs)), str(max(xs))])
        # Only the lowest and highest point per task can affect a vertical extremum.
        grouped = {t: [] for t in sorted(base)}
        for p in points:
            grouped[p[3]].append(p)
        lower = endpoint([min(ps) for ps in grouped.values()], left, right, 1)
        upper = endpoint([max(ps) for ps in grouped.values()], left, right, -1)
        a, b = F(lower["value"]), F(upper["value"])
        feasible = a <= hi and lo <= b
        # Interpolating the endpoint witnesses hits max(a,lo) when feasible.
        mix = None if not feasible else str((max(a, lo) - a) / (b - a) if a != b else F(0))
        return dict(lower=lower, upper=upper, feasible=feasible, upper_share=mix)

    return dict(
        schema="vsa.certificate.v1",
        reference=ref,
        fixed={n: solve([n]) for n in sorted(runs) if n != ref},
        convex_mixtures_including_reference=solve(sorted(runs)),
    )
