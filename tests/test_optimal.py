"""Direct width strategy checks against a separate minimal-conflict enumerator."""
from itertools import combinations
from math import comb
from pathlib import Path
from random import Random
import runpy

import pytest

search = runpy.run_path(str(Path(__file__).resolve().parents[1] /
                            "research/uncertainty/optimal.py"))["search"]


def check(n, r, failures):
    history = []

    def feasible(a):
        assert a <= frozenset(range(n))
        history.append(a)
        return not any(b <= a for b in failures)

    ans = search(n, r, feasible)
    if failures:
        assert ans in failures
        assert len(ans) == min(map(len, failures))
    else:
        assert ans is None
    assert len(history) <= comb(n, min(r, n // 2)) + 1
    return len(history)


def families(labels):
    yield ()
    for i, a in enumerate(labels):
        for rest in families([b for b in labels[i + 1:] if not (a <= b or b <= a)]):
            yield (a,) + rest


def test_all_small():
    count = 0
    for n in range(2, 6):
        for r in range(1, n):
            labels = [frozenset(a) for j in range(r + 2) for a in combinations(range(n), j)]
            costs = [check(n, r, failures) for failures in families(labels)]
            count += len(costs)
            assert max(costs) == comb(n, min(r, n // 2)) + 1
    assert count == 24000


def test_pair_boundaries():
    for n in range(4, 51):
        for j in range(3):
            for a in combinations(range(n), j):
                check(n, 1, [frozenset(a)])
        check(n, 1, [])


def test_ties_and_redundant_failures():
    rng = Random(76)
    for _ in range(2000):
        n = rng.randrange(2, 12)
        r = rng.randrange(1, n + 2)
        check(n, r, [frozenset(rng.sample(range(n), rng.randrange(min(r + 1, n) + 1)))
                     for _ in range(rng.randrange(10))])


def test_contract():
    with pytest.raises(TypeError):
        search(4, 1, lambda _: 1)
    with pytest.raises(ValueError):
        search(5, 0, lambda _: True)
