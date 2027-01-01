"""Independent exact check of the seven-label dual bounds, without SciPy."""

import json
from fractions import Fraction
from functools import cache
from math import comb
from pathlib import Path


def check(rank, depth, weights):
    """Residual state has surviving defects by size and a set of thresholds."""
    assert len(weights) == 16 and all(type(x) is int and x >= 0 for x in weights)
    assert all(not weights[8 + i] for i in range(rank + 1, 7))
    assert all(not weights[i] or i <= rank or (6 <= i <= rank + 1) for i in range(8))
    groups = tuple(comb(7, i) if weights[i] else 0 for i in range(8))
    pure = frozenset(i for i in range(8) if weights[8 + i])

    @cache
    def best(k, defects, thresholds):
        # A threshold through j and a defect at j+1 share an answer.
        value = weights[15] if 7 in thresholds else 0
        for i, count in enumerate(defects):
            gain = weights[i] if count else 0
            if i - 1 in thresholds:
                gain += weights[i + 7]
            value = max(value, gain)
        if k:
            for j in range(8):
                no = frozenset(i for i in thresholds if i < j)
                for hit in range(int(defects[j] > 0) + 1):
                    if hit == 0 and defects[j] == comb(7, j):
                        continue
                    failed = defects[:j] + (hit,) + (0,) * (7 - j)
                    passed = (0,) * j + (defects[j] - hit,) + defects[j + 1:]
                    if not (no or any(failed)) or not (thresholds - no or any(passed)):
                        continue
                    value = max(value, best(k - 1, failed, no)
                                + best(k - 1, passed, thresholds - no))
        return value

    total = sum(x * weights[j] for j, x in enumerate(groups)) + sum(weights[8:])
    value = Fraction(best(depth, groups, pure), total)
    best.cache_clear()
    return value


def audit():
    if not __debug__:
        raise RuntimeError("run without -O")
    data = json.loads(Path(__file__).with_name("seven_prices.json").read_text())
    pending = {(r, k) for r in range(4, 7) for k in range(3, 35)}
    for r, k, ratio, weights in data:
        pending.remove((r, k))
        assert check(r, k, weights) == Fraction(ratio), (r, k)
    assert not pending
    print(len(data), "seven-label upper bounds checked")


if __name__ == "__main__":
    audit()
