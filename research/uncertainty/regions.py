"""Minimum affine representations and exact extensions of labelled projection."""
from fractions import Fraction as Q
from itertools import combinations
from math import comb

if __package__:
    from .projection import Projection, Row, dot, exact, normalized, orthant, verify_cut
else:
    from projection import Projection, Row, dot, exact, normalized, orthant, verify_cut


def separator(c, others, limit):
    """Find a nonnegative point strictly violating c with all competitors strict.

    For monotone nonconstant cuts, any strict violation can be moved slightly
    towards the all-ones direction to make every other inequality strict.
    """
    m = len(c.v)-1
    rows = [Row(None, tuple(-int(i == j) for i in range(m)), 0, (0,)) for j in range(m)]
    rows.append(Row(None, c.v[:-1], -c.v[-1], (-1,)))
    for d in others:
        rows.append(Row(None, tuple(-v for v in d.v[:-1]), d.v[-1], (-1,)))
    model = Projection(rows, pair_limit=limit)
    # All coefficients on epsilon are nonpositive. Search (0,1].
    cap = Q(1)
    for d in model.cuts:
        slope, b = d.v
        if slope > 0:
            raise ArithmeticError("Unexpected nonmonotone margin")
        if b <= 0:
            return None
        if slope < 0:
            cap = min(cap, Q(b, -slope))
    x = model.witness((cap,))
    if x is None:
        raise ArithmeticError("Lost separator witness")
    return x, cap


def minimum_basis(cuts, *, pair_limit=250_000):
    """Minimum labelled affine basis over the nonnegative orthant.

    Return retained cuts and strict counterexamples. A midpoint packing of
    the same size certifies a lower bound against *arbitrary* affine replacements.
    """
    cuts = tuple(cuts)
    if len({len(c.v) for c in cuts}) > 1:
        raise ValueError("Mixed parameter dimensions")
    keep = list(orthant(cuts))
    points = {}
    for c in list(keep):
        relevant = [d for d in keep if d != c and d.labels <= c.labels]
        sep = separator(c, relevant, pair_limit)
        if sep is None:
            keep.remove(c)
        else:
            points[c] = sep
    if not keep:
        return (), ()
    eps = min(t for _, t in points.values())
    private = []
    for c in keep:
        x, _ = points[c]
        slope = sum(c.v[:-1])
        # Normalize the amount of violation to eps. This only increases other slacks.
        step = (-eps-c.slack(x))/slope if slope else Q(0)
        private.append(tuple(t+step for t in x))
    verify_packing(keep, private)
    return tuple(keep), tuple(private)


def verify_packing(cuts, points):
    """Check the minimum-size lower bound with no elimination or LP calls."""
    pairs = list(zip(cuts, points, strict=True))
    for i, (c, x) in enumerate(pairs):
        if any(exact(t) < 0 for t in x) or c.slack(x) >= 0:
            raise ValueError("Expected a strict violation in the domain")
        if any(d.labels < c.labels and d.slack(x) < 0 for d in cuts):
            raise ValueError("Failure support is not minimal")
        for d, y in pairs[:i]:
            if c.labels == d.labels:
                mid = tuple((exact(a)+exact(b))/2 for a, b in zip(x, y, strict=True))
                if any(e.labels <= c.labels and e.slack(mid) < 0 for e in cuts):
                    raise ValueError("Missing feasible midpoint")


def unique_solution(matrix, rhs, n):
    """Exact rectangular elimination, returning None for deficient rank or inconsistency."""
    a = [[*map(Q, row), Q(b)] for row, b in zip(matrix, rhs, strict=True)]
    for j in range(n):
        k = next((i for i in range(j, len(a)) if a[i][j]), None)
        if k is None:
            return None
        a[k], a[j] = a[j], a[k]
        a[j] = [v/a[j][j] for v in a[j]]
        for i in range(len(a)):
            if i != j and a[i][j]:
                a[i] = [u-a[i][j]*v for u, v in zip(a[i], a[j], strict=True)]
    return None if any(row[-1] for row in a[n:]) else [row[-1] for row in a[:n]]


def alternatives(rows, *, limit=250_000):
    """Vertices of {y >= 0 : Aᵀy = 0, sum y = 1}, shared by all RHS queries."""
    rows = tuple(rows)
    if not rows:
        raise ValueError("Empty source")
    n, m = len(rows[0].a), len(rows[0].d)
    if any((len(r.a), len(r.d)) != (n, m) for r in rows):
        raise ValueError("Mixed dimensions")
    sizes = range(1, min(n+1, len(rows))+1)
    if sum(comb(len(rows), k) for k in sizes) > limit:
        raise OverflowError("Alternative basis limit exceeded")
    cuts = []
    for k in sizes:
        for idx in combinations(range(len(rows)), k):
            block = [rows[i] for i in idx]
            mat = [[1]*k, *zip(*(r.a for r in block), strict=True)]
            y = unique_solution(mat, [1]+[0]*n, k)
            if y is None or min(y) <= 0:
                continue
            coeff = [dot(y, col) for col in zip(*[(*r.d, r.b) for r in block], strict=True)]
            labels = frozenset(r.label for r in block if r.label is not None)
            c = normalized(coeff, labels, dict(zip(idx, y, strict=True)))
            verify_cut(rows, c)
            cuts.append(c)
    return tuple(cuts)


def pooled(label, numerator, denominator, lo, hi, *, params=0, rms=False):
    """Bound a ratio of pooled sums or its nonnegative square root.

    Variables are the first n-1 simplex weights. Include simplex() once.
    For RMS, pass sums of squared errors and positive counts.
    """
    a, b = tuple(map(exact, numerator)), tuple(map(exact, denominator))
    lo, hi = exact(lo), exact(hi)
    if not b or len(a) != len(b) or min(b) <= 0 or lo > hi or params < 0:
        raise ValueError("Invalid pooled inputs or nonpositive denominator")
    if rms:
        if min(a) < 0 or lo < 0:
            raise ValueError("RMS uses nonnegative inputs and bounds")
        lo, hi = lo**2, hi**2
    result = []
    for sign, target in [(-1, lo), (1, hi)]:
        coeff = [sign*(u-target*v) for u, v in zip(a, b, strict=True)]
        result.append(Row(label, tuple(x-coeff[-1] for x in coeff[:-1]), -coeff[-1], (0,)*params))
    return result


def simplex(n, params=0):
    if n < 1 or params < 0:
        raise ValueError("Invalid dimensions")
    return [Row(None, (1,)*(n-1), 1, (0,)*params)] + [
        Row(None, tuple(-int(i == j) for i in range(n-1)), 0, (0,)*params) for j in range(n-1)]


def latent(rows, center, factors):
    """Substitute p = center + factors z. Shared z captures correlation."""
    center = tuple(map(exact, center))
    factors = tuple(tuple(map(exact, r)) for r in factors)
    if len(factors) != len(center) or len({len(r) for r in factors}) > 1:
        raise ValueError("Invalid factor dimensions")
    cols = list(zip(*factors, strict=True))
    return [Row(r.label, r.a, r.b+dot(r.d, center), tuple(dot(r.d, v) for v in cols))
            for r in rows]


def robust(rows, center, factors, *, adaptive=False):
    """All active. Fixed weights for all z, or fresh weights per z in [-1,1]^k."""
    transformed = latent(rows, center, factors)
    if adaptive:
        return all(c.v[-1] >= sum(map(abs, c.v[:-1])) for c in Projection(transformed).cuts)
    tightened = [Row(r.label, r.a, r.b-sum(map(abs, r.d)), ()) for r in transformed]
    return Projection(tightened).minimum(()) is None


def verify_basis(source, basis, points, *, limit=250_000):
    """Independently check both bounds without Fourier–Motzkin elimination.

    For unit thresholds find a convex combination of applicable retained
    normals below each deleted normal. Enumerate basic solutions on the
    simplex of multipliers, including the case of an impossible zero normal.
    """
    source, basis = tuple(source), tuple(basis)
    if any(c not in source for c in basis):
        raise ValueError("Basis must be a subfamily")
    verify_packing(basis, points)
    remaining = limit
    for target in source:
        if any(v < 0 for v in target.v[:-1]):
            raise ValueError("Expected monotone cuts")
        if target.v[-1] >= 0 or target in basis:
            continue
        pool = [c for c in basis if c.labels <= target.labels]
        if any(c.v[-1] >= 0 for c in pool):
            raise ValueError("Expected a positive threshold")
        v = tuple(Q(t, -target.v[-1]) for t in target.v[:-1])
        normals = [tuple(Q(t, -c.v[-1]) for t in c.v[:-1]) for c in pool]
        found = False
        for k in range(1, min(len(v)+1, len(normals))+1):
            for block in combinations(normals,k):
                cols = tuple(zip(*block, strict=True))
                for active in combinations(range(len(v)),k-1):
                    remaining -= 1
                    if remaining < 0:
                        raise OverflowError("Verification limit exceeded")
                    w = unique_solution([[1]*k]+[cols[i] for i in active],
                                        [1]+[v[i] for i in active], k)
                    if w and min(w) >= 0 and all(dot(w,c) <= u for c,u in zip(cols,v,strict=True)):
                        found = True
                        break
                if found:
                    break
            if found:
                break
        if not found:
            raise ValueError("No implication certificate for a removed cut")
