"""Audit the two kinds of seeds independently of the probability calculation."""
from collections import Counter
from fractions import Fraction
from itertools import combinations, permutations
from pathlib import Path
from random import Random
import runpy

import pytest

thin = runpy.run_path(str(Path(__file__).resolve().parents[1] / "research/uncertainty/thin.py"))


def test_exact_marginals():
    class Fixed:
        def sample(self, population, size):
            return order

    insured, guessed = Counter(), Counter()
    for order in permutations(range(6)):
        _, a, _ = thin["draw"](6, 2, 12, Fixed())
        _, b, rest = thin["draw"](6, 2, 13, Fixed())
        insured.update(a)
        guessed.update([*b, rest[0]])
    assert len(insured) == len(guessed) == 15
    for t, count in insured.items():
        assert count == 720 * 12 // 15
        assert guessed[t] == 720 * 14 // 15
        p = Fraction(14, 17)
        assert p * count + (1 - p) * guessed[t] == 720 * p


@pytest.mark.parametrize("n,r", [(24, 1), (6, 2), (8, 3), (10, 4)])
def test_promised_worlds(n, r):
    rng = Random(n)
    low, width = thin["limits"](n, r)
    cells = [frozenset(c) for j in range(r + 2) for c in combinations(range(n), j)]
    for size in {low, width - 1}:
        core, chosen, rest = thin["draw"](n, r, size, rng)
        for guess in [None, rest[0]]:
            for edges in [[], *[[e] for e in cells], *[rng.sample(cells, 5) for _ in range(50)]]:
                answer, used = thin["run"](n, r, core, chosen, guess,
                                           lambda t: all(not e <= t for e in edges))
                assert used <= size + int(guess is None)
                rank = min(map(len, edges), default=n + 1)
                wins = {e for e in edges if len(e) == rank}
                if rank < r or (rank > r and guess is None) or (
                    rank == r and wins.intersection([*chosen, guess])
                ):
                    assert answer in (wins or {None})


def test_sampling_boundaries():
    rng = Random(31)
    search = thin["search"]
    for _ in range(100):
        _, cost = search(6, 2, Fraction(14, 17), rng, lambda t: len(t) <= 2)
        assert cost == 13
        _, cost = search(6, 2, Fraction(1, 4), rng, lambda t: len(t) <= 2, expected=True)
        assert cost in {0, 13}
    with pytest.raises(ValueError):
        search(6, 2, Fraction(1, 5), rng, lambda t: True, expected=True)
    with pytest.raises(ValueError):
        search(6, 2, Fraction(1), rng, lambda t: True)
