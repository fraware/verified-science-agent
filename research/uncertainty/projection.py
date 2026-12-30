"""Exact labelled Fourier–Motzkin projection for small affine report panels.

Each row represents a.x <= b + d.p. A None label denotes a permanent
constraint. Project once, then vary both the real parameter vector and the
set of active reports. The Python evaluator accepts exact rational queries.
"""
from __future__ import annotations

from dataclasses import dataclass
from fractions import Fraction as Q
from itertools import chain, combinations
from math import comb, gcd, lcm
from typing import Iterable, Sequence


def exact(x):
    if type(x) not in (int, Q):
        raise TypeError("Expected int or Fraction")
    return Q(x)


def dot(a, b):
    return sum((x*y for x, y in zip(a, b, strict=True)), Q(0))


@dataclass(frozen=True)
class Row:
    label: int | None
    a: tuple
    b: Q
    d: tuple

    def __post_init__(self):
        if self.label is not None and (type(self.label) is not int or self.label < 0):
            raise ValueError("Labels must be nonnegative integers or None")
        object.__setattr__(self, "a", tuple(map(exact, self.a)))
        object.__setattr__(self, "b", exact(self.b))
        object.__setattr__(self, "d", tuple(map(exact, self.d)))


@dataclass(frozen=True)
class Cut:
    # v encodes the coefficients of b + d.p - a.x, with constant last.
    v: tuple[int, ...]
    labels: frozenset[int]
    prices: tuple[tuple[int, Q], ...]

    def slack(self, point):
        return self.v[-1] + dot(self.v[:-1], point)


def normalized(v, labels, prices):
    """Positive rescaling preserves direction and the supporting prices."""
    den = lcm(*(x.denominator for x in v))
    values = tuple(int(den*x) for x in v)
    g = gcd(*values) or 1
    return Cut(tuple(x//g for x in values), labels,
               tuple((i, Q(den, g)*y) for i, y in sorted(prices.items())))


def source(row, i):
    labels = frozenset() if row.label is None else frozenset([row.label])
    return normalized((*(-x for x in row.a), *row.d, row.b), labels, {i: Q(1)})


def combine(pos, neg, col):
    left, right = -neg.v[col], pos.v[col]
    coeff = tuple(left*x + right*y for x, y in zip(pos.v, neg.v, strict=True))
    prices = {i: left*q for i, q in pos.prices}
    for i, q in neg.prices:
        prices[i] = prices.get(i, Q(0)) + right*q
    return normalized(coeff, pos.labels | neg.labels, prices)


def reduce_rows(rows):
    """Keep incomparable histories even when their inequalities coincide."""
    groups = {}
    for c in rows:
        if not any(c.v[:-1]) and c.v[-1] >= 0:
            continue
        group = groups.setdefault(c.v, [])
        if any(old.labels <= c.labels for old in group):
            continue
        group[:] = [old for old in group if not c.labels < old.labels]
        group.append(c)
    return tuple(c for group in groups.values() for c in group)


def verify_cut(rows: Sequence[Row], cut: Cut):
    """Recompute a terminal nonnegative combination from the original rows."""
    if not rows or any(type(v) is not int for v in cut.v):
        raise ValueError("Expected source rows and integer cut coefficients")
    n, m = len(rows[0].a), len(rows[0].d)
    if any((len(r.a), len(r.d)) != (n, m) for r in rows):
        raise ValueError("Inconsistent source dimensions")
    total = [Q(0)]*(n+m+1)
    labels = set()
    for i, q in cut.prices:
        if type(i) is not int or not 0 <= i < len(rows) or exact(q) <= 0:
            raise ValueError("Invalid source multiplier")
        r = rows[i]
        if r.label is not None:
            labels.add(r.label)
        for j, x in enumerate((*(-a for a in r.a), *r.d, r.b)):
            total[j] += q*x
    if labels != cut.labels or any(total[:n]) or tuple(total[n:]) != cut.v:
        raise ValueError("Invalid projected inequality or support")


def orthant(cuts):
    """Pareto reduction for nonnegative parameters with monotone slack."""
    if any(v < 0 for c in cuts for v in c.v[:-1]):
        raise ValueError("Orthant optimization needs nonnegative shift coefficients")

    def dominates(a, b):
        # Both intercepts are strictly negative. Normalize the required RHS to 1.
        return a.labels <= b.labels and all(
            x*(-b.v[-1]) <= y*(-a.v[-1])
            for x, y in zip(a.v[:-1], b.v[:-1], strict=True)
        )

    kept = []
    for c in sorted(cuts, key=lambda x: len(x.labels)):
        if c.v[-1] >= 0 or any(dominates(old, c) for old in kept):
            continue
        kept = [old for old in kept if not dominates(c, old)]
        kept.append(c)
    return tuple(kept)


class Projection:
    """Retain stages for exact back-substitution and negative certificates."""

    def __init__(self, rows: Iterable[Row], *, nonnegative=False, pair_limit=250_000):
        self.nonnegative = nonnegative
        self.rows = tuple(rows)
        if not self.rows:
            raise ValueError("At least one row is needed to infer dimensions")
        self.n, self.m = len(self.rows[0].a), len(self.rows[0].d)
        if any((len(r.a), len(r.d)) != (self.n, self.m) for r in self.rows):
            raise ValueError("Inconsistent variable or parameter dimensions")
        if type(pair_limit) is not int or pair_limit < 0:
            raise ValueError("Invalid pair limit")
        self.labels = frozenset(r.label for r in self.rows if r.label is not None)
        current = reduce_rows(source(r, i) for i, r in enumerate(self.rows))
        remaining = set(range(self.n))
        self.stages = []
        self.pairs = 0
        while remaining:
            def cost(j):
                return (sum(c.v[j] > 0 for c in current)*sum(c.v[j] < 0 for c in current), j)

            count, j = min(map(cost, remaining))
            if self.pairs + count > pair_limit:
                raise OverflowError("Elimination pair budget exceeded, no verdict")
            self.pairs += count
            self.stages.append((j, current))
            pos = [c for c in current if c.v[j] > 0]
            neg = [c for c in current if c.v[j] < 0]
            zero = [c for c in current if not c.v[j]]
            remaining.remove(j)
            current = reduce_rows(chain(zero, (combine(u, v, j) for u in pos for v in neg)))
        self.cuts = tuple(Cut(c.v[self.n:], c.labels, c.prices) for c in current)
        for c in self.cuts:
            verify_cut(self.rows, c)
        self.raw_count = len(self.cuts)
        if nonnegative:
            self.cuts = orthant(self.cuts)

    def query(self, params, active=None):
        p = tuple(map(exact, params))
        if self.nonnegative and any(x < 0 for x in p):
            raise ValueError("Negative parameter outside compiled domain")
        s = self.labels if active is None else frozenset(active)
        if len(p) != self.m or any(type(i) is not int for i in s) or not s <= self.labels:
            raise ValueError("Unknown report or incorrect parameter count")
        return p, s

    def minimum(self, params, active=None):
        """Return a globally smallest conflicting report set with its cut, or None."""
        p, s = self.query(params, active)
        return min((c for c in self.cuts if c.labels <= s and c.slack(p) < 0),
                   key=lambda c: (len(c.labels), sorted(c.labels)), default=None)

    def conflicts(self, params, active=None):
        """All inclusion-minimal conflicts, including the empty permanent failure."""
        p, s = self.query(params, active)
        bad = {c.labels for c in self.cuts if c.labels <= s and c.slack(p) < 0}
        return frozenset(t for t in bad if not any(u < t for u in bad))

    def witness(self, params, active=None):
        """Return a checked feasible solution or None for a certified conflict."""
        p, s = self.query(params, active)
        if self.minimum(p, s) is not None:
            return None
        x = [Q(0)]*self.n
        for j, stage in reversed(self.stages):
            lo, hi = [], []
            for c in stage:
                if c.labels <= s and c.v[j]:
                    (lo if c.v[j] > 0 else hi).append(-c.slack((*x, *p))/c.v[j])
            x[j] = max(lo) if lo else min(hi, default=Q(0))
        for r in self.rows:
            if (r.label is None or r.label in s) and dot(r.a, x) > r.b + dot(r.d, p):
                raise ArithmeticError("Invalid reconstructed witness")
        return tuple(x)


def panel(values, bounds, relax):
    """Dataset means. relax[i] specifies the upper-endpoint shifts per parameter."""
    if not values or not values[0] or not relax:
        raise ValueError("Need metrics, datasets and a shift vector per metric")
    n, m = len(values[0])-1, len(relax[0])
    zero = (0,)*m
    rows = [Row(None, (1,)*n, 1, zero)]
    for j in range(n):
        rows.append(Row(None, tuple(-int(i == j) for i in range(n)), 0, zero))
    for label, (a, (lo, hi), d) in enumerate(zip(values, bounds, relax, strict=True)):
        if len(a) != n+1 or exact(lo) > exact(hi):
            raise ValueError("Invalid metric or interval")
        ref = exact(a[-1])
        delta = tuple(exact(x)-ref for x in a[:-1])
        rows.append(Row(label, delta, hi-ref, d))
        rows.append(Row(label, tuple(-x for x in delta), ref-lo, zero))
    return rows


@dataclass(frozen=True)
class MinimumProof:
    failure: Cut
    witnesses: tuple[tuple[Q, ...], ...]


def satisfied(rows, p, x):
    """Return all reports simultaneously satisfied by this one witness."""
    failed = {r.label for r in rows if dot(r.a, x) > r.b + dot(r.d, p)}
    if None in failed:
        raise ValueError("Witness violates a permanent constraint")
    return {r.label for r in rows if r.label is not None} - failed


def smaller_layer(s, k, limit):
    """Every smaller subset extends to a member of the (k-1)-st layer."""
    if k == 0:
        return ()
    if comb(len(s), k-1) > limit:
        raise OverflowError("Cover limit exceeded, no optimality certificate")
    return combinations(sorted(s), k-1)


def certify(projection, params, active=None, *, limit=100_000):
    """Optional independent proof of optimality for a failing query."""
    p, s = projection.query(params, active)
    failure = projection.minimum(p, s)
    if failure is None:
        raise ValueError("No conflict to certify")
    covers, points = [], []
    for subset in smaller_layer(s, len(failure.labels), limit):
        if any(c.issuperset(subset) for c in covers):
            continue
        x = projection.witness(p, subset)
        if x is None:
            raise ArithmeticError("Smaller failure found")
        covers.append(satisfied(projection.rows, p, x))
        points.append(x)
    return MinimumProof(failure, tuple(points))


def verify_minimum(rows, params, active, proof, *, limit=100_000):
    """Check using only original inequalities. No projection or solver calls."""
    rows = tuple(rows)
    p = tuple(map(exact, params))
    s = frozenset(active)
    if not rows or any(type(i) is not int for i in s) or not s <= {r.label for r in rows if r.label is not None}:
        raise ValueError("Unknown panel")
    c = proof.failure
    verify_cut(rows, c)
    if not c.labels <= s or c.slack(p) >= 0:
        raise ValueError("No active strict contradiction")
    covers = [satisfied(rows, p, tuple(map(exact, x))) for x in proof.witnesses]
    for subset in smaller_layer(s, len(c.labels), limit):
        if not any(v.issuperset(subset) for v in covers):
            raise ValueError("Incomplete coverage of smaller report sets")
