"""Cross-check transport certificates against the ledger and Lean definitions."""

import json
import re
import runpy
from fractions import Fraction as F
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
FOLDER = ROOT / "research/uncertainty/table1"
SHIFT = runpy.run_path(str(FOLDER / "shift.py"))
solve = SHIFT["solve"]


def test_transport_vertices():
    # One atom, a rank-deficient edge, and a three-atom optimum.
    assert solve([2], [3], (2, 2), (3, 3))[0] == 0
    assert solve([1, 1], [1, 3], (1, 1), (2, 2))[0] == 0
    assert solve([1, 3], [1, 3], (1, 1), (3, 3))[0] == 1
    assert solve([1, 3], [1, 3], (2, 2), (F(3, 2), F(3, 2)))[0] == F(1, 4)
    assert solve([1, 3], [1, 3], (2, 3), (1, 2))[0] == 0
    assert solve([1, 3], [1, 3], (4, 5), (1, 2)) is None
    with pytest.raises(ValueError):
        solve([1.0], [3])
    with pytest.raises(ValueError):
        solve([1], [2], (2, 1))


def test_two_task_closed_form():
    # On a segment x=y=1+4t the answer is the distance between t intervals.
    intervals = [(i, j) for i in range(1, 6) for j in range(i, 6)]
    for a, b in intervals:
        for c, d in intervals:
            expected = F(max(0, a - d, c - b), 4)
            assert solve([1, 5], [1, 5], (a, b), (c, d))[0] == expected


def test_lean_and_ledger():
    report = SHIFT["report"]()
    assert report == json.loads((FOLDER / "shift.json").read_bytes())
    ledger = json.loads((FOLDER.parent / "trace/aggregate.json").read_bytes())["runs"]
    lean = (ROOT / "formal/Table1.lean").read_text(encoding="utf-8")
    for mode, name in [("run_4", "fixedShift"), ("relaxed", "relaxedShift")]:
        result = report[mode]
        fraction = re.search(rf"def {name} : ℝ :=\s+(\d+) / (\d+)", lean)
        assert fraction
        threshold = F(int(fraction[1]), int(fraction[2]))
        assert threshold == F(result["total_variation"])
        w, v = [list(map(F, result[k])) for k in ("reference", "candidate")]
        assert sum(w) == sum(v) == 1 and min(w + v) >= 0
        assert sum(abs(a - b) for a, b in zip(w, v, strict=True)) == 2 * threshold
        if mode == "run_4":
            assert result["runs"] == [4] * 4
        tasks = report["tasks"]
        assert sorted(ledger["run_0"]) == tasks
        x = [F(ledger["run_0"][t]) for t in tasks]
        y = [F(ledger[f"run_{i}"][t]) for i, t in zip(result["runs"], tasks, strict=True)]
        assert sum(a * b for a, b in zip(w, x, strict=True)) == F("0.44085")
        assert sum(a * b for a, b in zip(v, y, strict=True)) == F("0.34735")
        # Check every admissible transport arc, without using the solver.
        m, b, lo, cap = [F(result[k]) for k in ("slope", "intercept", "floor", "cap")]
        assert m > 0 and cap > lo
        assert m * F("0.44085") + b - F("0.34735") == threshold * (cap - lo)
        for i, xi in enumerate(x):
            for j, task in enumerate(tasks):
                for run in [4] if mode == "run_4" else range(6):
                    assert m * xi + b - F(ledger[f"run_{run}"][task]) <= (cap - lo) * (i != j)
