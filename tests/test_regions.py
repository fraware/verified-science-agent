"""Cross-check projection, lower bounds, rational pooling and quantifiers."""
from fractions import Fraction as Q
from itertools import product
from pathlib import Path
from random import Random
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "research/uncertainty"))
try:
    from projection import Cut, Projection, Row, panel
    from regions import (alternatives, minimum_basis, pooled, robust, simplex,
                         verify_basis, verify_packing)
finally:
    sys.path.pop(0)


def reject(error, f):
    try:
        f()
    except error:
        return
    raise AssertionError("Invalid input accepted")


def test_exact_basis():
    # Three normals are pairwise incomparable. The midpoint one is redundant.
    cuts = tuple(Cut(v, frozenset({1}), ()) for v in [(1,0,-1), (0,1,-1), (1,1,-2)])
    basis, points = minimum_basis(cuts)
    assert len(basis) == 2 and len({c.labels for c in basis}) == 1
    verify_basis(cuts, basis, points)
    reject(ValueError, lambda: verify_basis(cuts, basis[:1], points[:1]))
    reject(ValueError, lambda: verify_packing(basis, [(0,0), (0,0)]))
    reject(OverflowError, lambda: verify_basis(cuts, basis, points, limit=0))
    permanent = Cut((0,0,-1), frozenset(), ())
    b, pts = minimum_basis((*cuts, permanent))
    assert b == (permanent,)
    verify_basis((*cuts, permanent), b, pts)
    assert minimum_basis(()) == ((), ())


def test_nonlinear():
    # Pooled ratio at equal weights is 9/10. The mean of ratios is 1/2.
    half = Row(None, (1,), Q(1,2), ())
    fixed = [*simplex(2),half,Row(None,(-1,),-Q(1,2),())]
    for target, fits in [(Q(9,10),True),(Q(1,2),False)]:
        rows = fixed+pooled(0,[0,9],[1,9],target,target)
        assert (Projection(rows).minimum(()) is None) == fits
    rms = fixed+pooled(0,[0,8],[1,1],2,2,rms=True)
    assert Projection(rms).witness(()) == (Q(1,2),)
    reject(ValueError, lambda: pooled(0,[1],[0],0,1))
    reject(ValueError, lambda: pooled(0,[-1],[1],0,1,rms=True))


def test_quantifiers():
    # x <= p0, x >= p1. Along the diagonal adaptive feasibility holds.
    rows = [Row(0,(1,),0,(1,0)),Row(1,(-1,),0,(0,-1))]
    assert robust(rows,[0,0],[[1],[1]],adaptive=True)
    assert not robust(rows,[0,0],[[1],[1]])
    assert not robust(rows,[0,0],[[1,0],[0,1]],adaptive=True)
    assert robust(rows,[1,-1],[[1],[1]])
    reject(ValueError, lambda: robust(rows,[0,0],[[1]]))


def test_all_subsets():
    rng = Random(88021)
    for n in (1,2,3):
        for _ in range(4):
            rows = panel([[rng.randrange(-2,4) for _ in range(n)] for _ in range(3)],
                         [(0,1)]*3, [(1,0),(0,1),(1,1)])
            fm = Projection(rows, nonnegative=True)
            alt = alternatives(rows)
            basis, points = minimum_basis(alt)
            verify_basis(alt, basis, points)
            for mask in range(8):
                s = {i for i in range(3) if mask & (1 << i)}
                for p in product((0,Q(1,2),2),repeat=2):
                    feasible = fm.witness(p,s) is not None
                    for cuts in (alt,basis):
                        assert feasible == all(c.slack(p)>=0 for c in cuts if c.labels<=s)
    reject(OverflowError, lambda: alternatives(rows,limit=0))


def test_transversals():
    for d in (1,2,3):
        for m in (1,2,3):
            rows = [Row(i*m+j, tuple(-int(h==i) for h in range(d)), -1, ())
                    for i in range(d) for j in range(m)]
            rows.extend(Row(d*m+j,(1,)*d,d-1,()) for j in range(m))
            cuts = alternatives(rows)
            assert len(cuts) == m**(d+1)
            assert all(len(c.labels)==d+1 and c.slack(()) < 0 for c in cuts)
            assert len({c.labels for c in cuts}) == len(cuts)


def test_single_answer_flip():
    # Coordinates are nonnegative and sum to k. Only one of the 64
    # subpanels changes its verdict for each of the eight target choices.
    k, m = 3, 2
    labels = range(k*m)
    def instance(exceptions):
        rows = [Row(None, (1,)*k, k, ()), Row(None, (-1,)*k, -k, ())]
        for i in range(k):
            axis = tuple(int(i == j) for j in range(k))
            rows.append(Row(None, tuple(-x for x in axis), 0, ()))
            for b in range(m):
                j = m*i+b
                rows.append(Row(j, axis, int(j in exceptions), ()))
        return Projection(rows)

    base = instance(set())
    sets = [{j for j in labels if mask & (1 << j)} for mask in range(1 << (k*m))]
    for f in product(range(m), repeat=k):
        target = {i*m+v for i,v in enumerate(f)}
        other = instance(target)
        assert [s for s in sets if (base.minimum((),s) is None) !=
                (other.minimum((),s) is None)] == [target]


def test_benchmark_control():
    import runpy
    path = Path(__file__).resolve().parents[1] / "research/uncertainty"
    sys.path.insert(0,str(path))
    try:
        bench = runpy.run_path(str(path / "benchmark_regions.py"))
        case = next(c for c in bench["cases"]() if c[0] == "deletion-trap")
        result, _ = bench["compare"](*case)
        assert result["minimum"][0] == (0,)
        assert result["deletion"][0] == (1,2,3)
    finally:
        sys.path.pop(0)
