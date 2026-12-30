"""Cross-check labelled projection with independent exact minimax enumeration."""
from dataclasses import replace
from fractions import Fraction as Q
from itertools import combinations
from pathlib import Path
from random import Random
import runpy
import sys
import importlib.util

BASE = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location("vsa_projection", BASE / "research/uncertainty/projection.py")
P = importlib.util.module_from_spec(SPEC)
sys.modules[SPEC.name] = P
SPEC.loader.exec_module(P)
SOLVE = runpy.run_path(str(BASE / "research/uncertainty/table1/panel.py"))["solve"]


def rejects(error, f):
    try:
        f()
    except error:
        return
    raise AssertionError(f"Expected {error.__name__}")


def crosscheck(values, bounds, shifts, projection, p):
    expected = []
    for k in range(1, len(values)+1):
        for s in combinations(range(len(values)), k):
            intervals = [(bounds[j][0], bounds[j][1]+P.dot(shifts[j], p)) for j in s]
            result = SOLVE([values[j] for j in s], intervals)
            bad = Q(result["signed_gap"]) > 0
            witness = projection.witness(p, s)
            assert bad == (witness is None)
            if bad and not any(t <= set(s) for t in expected):
                expected.append(frozenset(s))
    assert projection.conflicts(p) == frozenset(expected)
    c = projection.minimum(p)
    if expected:
        assert c.labels == expected[0] and c.slack(p) < 0
        P.verify_cut(projection.rows, c)
    else:
        assert c is None


def test_archived_frontiers():
    values = runpy.run_path(str(BASE / "formal/row.py"))["data"]()
    bounds = [(Q(x), Q(y)) for x, y in [
        ("0.59375", "0.59385"), ("0.34725", "0.34735"),
        ("79.195", "79.205"), ("0.19745", "0.19755")]]
    shifts = [(0, 0), (0, 0), (1, 0), (0, 1)]
    proj = P.Projection(P.panel(values, bounds, shifts), nonnegative=True)
    assert len(proj.cuts) == 2
    assert {c.labels for c in proj.cuts} == {frozenset([1, 2, 3]), frozenset(range(4))}
    for c in proj.cuts:
        a, b, d = c.v
        x, y = Q(-d, a), Q(-d, b)
        for t in (0, Q(1, 2), 1):
            p = (t*x, (1-t)*y)
            assert proj.witness(p, c.labels) is not None
            assert proj.witness(tuple(q*(1-Q(1, 10**12)) for q in p), c.labels) is None
        crosscheck(values, bounds, shifts, proj, (x/2, y/2))
    for p in [(0, 0), (0, Q(1, 1000)), (Q(2, 5), Q(1, 5000))]:
        crosscheck(values, bounds, shifts, proj, p)
    for point in [(0, 0), (0, Q(1, 1000))]:
        proof = P.certify(proj, point)
        P.verify_minimum(proj.rows, point, range(4), proof)
        rejects(ValueError, lambda: P.verify_minimum(
            proj.rows, point, range(4), replace(proof, witnesses=())))
        rejects(OverflowError, lambda: P.certify(proj, point, limit=0))
    rejects(ValueError, lambda: proj.minimum((-1, 0)))
    rejects(OverflowError, lambda: P.Projection(proj.rows, pair_limit=0))
    c = proj.cuts[0]
    rejects(ValueError, lambda: P.verify_cut(proj.rows, replace(c, labels=frozenset())))
    rejects(ValueError, lambda: P.verify_cut(proj.rows, replace(c, prices=())))
    rejects(ValueError, lambda: P.verify_cut(proj.rows, replace(c, v=(1, 2, 3))))


def test_incomparable_histories_and_minimum():
    # Report 0 alone is impossible. Reports 1 and 2 fail only together.
    rows = [P.Row(0, (0,), -1, (1,)), P.Row(1, (1,), 0, (0,)),
            P.Row(2, (-1,), -1, (1,))]
    for flag in [True, False]:
        proj = P.Projection(rows, nonnegative=flag)
        assert proj.conflicts([0]) == {frozenset([0]), frozenset([1, 2])}
        assert proj.minimum([0]).labels == {0}
        assert proj.minimum([0], [1, 2]).labels == {1, 2}
        assert proj.minimum([1]) is None
        assert proj.witness([0], []) is not None
    bg = P.Projection([P.Row(None, (), -1, ())])
    assert bg.minimum([]).labels == set()
    assert bg.witness([]) is None
    rejects(TypeError, lambda: P.Row(0, (), 0.1, ()))
    rejects(ValueError, lambda: P.Projection([P.Row(0, (), 1, (-1,))], nonnegative=True))


def test_exact_random_panels():
    rng = Random(15811)
    for n in (1, 2, 3):
        for _ in range(4):
            values = [[rng.randrange(-2, 4) for _ in range(n)] for _ in range(4)]
            bounds = [(a, a+rng.randrange(3)) for a in [rng.randrange(-2, 3) for _ in values]]
            shifts = [tuple(rng.randrange(3) for _ in range(3)) for _ in values]
            rows = P.panel(values, bounds, shifts)
            for flag in (True, False):
                proj = P.Projection(rows, nonnegative=flag)
                crosscheck(values, bounds, shifts, proj, (Q(1, 3), 0, Q(1, 2)))
