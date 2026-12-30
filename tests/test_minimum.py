"""Small exact differential checks for affine and nonlinear report queries."""
from decimal import Decimal, localcontext
from fractions import Fraction as Q
from itertools import combinations, product
from math import comb
from pathlib import Path
from random import Random
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "research/uncertainty"))
try:
    from divergence import audit, _log
    from projection import Projection, Row
    from search import discover, smallest, sparse, tight_regime
    from signed import minimize
finally:
    sys.path.pop(0)


def subsets(n):
    return [frozenset(s) for k in range(n+1) for s in combinations(range(n), k)]


def test_search():
    # Exhaust every generating family on four labels, including duplicates
    # after downward closure. Compare both frontiers with direct enumeration.
    sets = subsets(4)
    seen = set()
    for bits in range(1 << len(sets)):
        es = [s for i, s in enumerate(sets) if bits >> i & 1]
        edges = frozenset(e for e in es if not any(t < e for t in es))
        if edges in seen:
            continue
        seen.add(edges)
        def fits(s):
            return not any(e <= s for e in edges)
        d = max(0, max(map(len, edges), default=0)-1)
        out = smallest(range(4), fits, d)
        assert out is None if not edges else out in edges and len(out) == min(map(len, edges))
        good = [s for s in sets if fits(s)]
        assert discover(range(4), fits) == (edges, {s for s in good if not any(s < t for t in good)})
        assert sparse(range(4), fits, d+1) == edges
    assert len(seen) == 168


def test_polynomial_oracle():
    primes = [2, 3, 5, 7, 11]
    for r in range(1, 4):
        for target in [None, *combinations(range(5), r)]:
            c = 0 if target is None else 1
            for i in target or ():
                c *= primes[i]
            rows = []
            for i, p in enumerate(primes):
                v = tuple((-p)**k + (c if k == r else 0) for k in range(1, r+1))
                for sign in (-1, 1):
                    rows.append(Row(i, tuple(sign*x for x in v), -sign, ()))
            model = Projection(rows)
            for s in subsets(5):
                assert (model.minimum((), s) is None) == (
                    len(s) <= r and (target is None or s != set(target)))
            calls = []
            def fits(s):
                calls.append(s)
                return model.minimum((), s) is None
            out = smallest(range(5), fits, r)
            if target:
                assert out == set(target)
            else:
                assert len(out) == r+1
                assert len({s for s in calls if len(s) == r}) == comb(5, r)


def test_relative_equations():
    x, y = (1, 0, 0), (0, 1, 0)
    nx, ny = (-1, 0, 0), (0, -1, 0)
    def rules(*vs):
        return [({1}, v) for v in vs]
    assert len(minimize(rules(x, nx, y, ny))) == 3
    assert len(minimize(rules(nx, ny), [x, y])) == 1
    assert len(minimize(rules(nx, ny, y), [x])) == 2
    assert len(minimize(rules(x, nx, y, ny), [x, nx])) == 2
    assert len(minimize(rules(x, nx, y, (0, -1, 1)))) == 4
    assert len(minimize(rules(x, (-1, 0, -1)))) == 1
    assert not minimize(rules(x), [(0, 0, -1)])
    assert len(minimize(rules(x) + [({2}, x), ({1, 2}, x)])) == 2
    assert len(minimize(rules(x) + [({2}, y), ({1, 2}, nx), ({1, 2}, ny)])) == 3


def test_signed_grid():
    rng = Random(107)
    for _ in range(40):
        rules = [(rng.choice(subsets(3)), tuple(rng.randint(-2, 2) for _ in range(3)))
                 for _ in range(6)]
        out = minimize(rules)
        assert len(out) <= len(rules)
        for s, x, y in product(subsets(3), range(-2, 3), range(-2, 3)):
            def valid(rows):
                return all(a*x+b*y+c >= 0 for t, (a, b, c) in rows if t <= s)
            assert valid(out) == valid(rules)


def test_logs_and_pool():
    with localcontext() as ctx:
        ctx.prec = 70
        def dec(x):
            return Decimal(x.numerator)/Decimal(x.denominator)
        for n in [1, 16, 128]:
            for x in [Q(1, 10**40), Q(3, 7), Q(1), Q(11, 3), Q(2**30)]:
                a, b = _log(x, n)
                assert dec(a) <= dec(x).ln() <= dec(b)
    p, q = (Q(9, 10), Q(1, 10)), (Q(1, 2),)*2
    pairs = [(p, q), (p[::-1], q)]
    assert audit(pairs, (0, 0)) == ("witness", q)
    assert audit(pairs, (0, 0), cells=1)[0] == "unknown"
    assert audit(pairs[:1], (0, Q(1, 4)))[0] == "excluded"
    assert audit(pairs, (1, 2))[0] == "excluded"


def test_exact_regime():
    for r in (1, 2, 3):
        n = 48
        assert tight_regime(n, r)
        for hidden in [None, frozenset(range(r)), frozenset(range(n-r, n))]:
            calls = []
            def threshold(s):
                calls.append(s)
                return len(s) <= r and s != hidden
            out = smallest(range(n), threshold, r)
            assert len(calls) <= comb(n, r)+1
            if hidden is None:
                assert len(calls) == comb(n, r)+1 and len(out) == r+1
            else:
                assert out == hidden
        for edge in [frozenset(), frozenset(range(r+1)), frozenset(range(0, 2*r+1, 2))]:
            calls = []
            def single(s):
                calls.append(s)
                return not edge <= s
            assert smallest(range(n), single, r) == edge
            assert len(calls) <= comb(n, r)+1


def test_sparse_budget():
    edges = [frozenset((i, i+1)) for i in range(0, 40, 2)]
    calls = 0
    def fits(s):
        nonlocal calls
        calls += 1
        return not any(e <= s for e in edges)
    assert sparse(range(1024), fits, 2) == set(edges)
    assert calls <= sum(comb(40, k) for k in range(3)) + 20*(2+2*11)
