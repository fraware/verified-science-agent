"""Recompute the finite-panel certificates, including incompatible triples."""

import json
import runpy
from fractions import Fraction as F
from itertools import combinations
from pathlib import Path

import pytest

HERE = Path(__file__).resolve().parents[1] / "research/uncertainty/table1"
solve = runpy.run_path(str(HERE / "panel.py"))["solve"]
shift = runpy.run_path(str(HERE / "shift.py"))


def test_pairs_do_not_certify_simultaneous_feasibility():
    # The three rows would require three weights of 1/2 each.
    rows = [[2, 1, 1], [1, 2, 1], [1, 1, 2]]
    target = (F(3, 2), F(3, 2))
    for pair in combinations(rows, 2):
        assert solve(pair, [target] * 2)["radius"] == "0"
    assert F(solve(rows, [target] * 3)["radius"]) == F(1, 6)
    assert solve([[0, 0], [0, 0]], [(0, 0)] * 2)["radius"] == "0"
    assert solve([[1]], [(2, 3)])["radius"] == "1"
    with pytest.raises(ValueError):
        solve([[1.0]], [(1, 2)])
    with pytest.raises(ValueError):
        solve([[1], [1, 2]], [(0, 1)] * 2)
    with pytest.raises(ValueError):
        solve([[1]], [(3, 2)])


def test_dual_and_primal_from_ledger(monkeypatch):
    monkeypatch.syspath_prepend(str(HERE))
    report = runpy.run_path(str(HERE / "panel.py"))["report"]()
    assert report == json.loads((HERE / "panel.json").read_bytes())
    original = json.loads((HERE.parent / "trace/aggregate.json").read_bytes())["runs"]
    assert report["printed"] == ["0.4409", "0.4221", "0.3934", "0.3473"]
    assert [r["runs"] for r in report["panels"]] == [[0, 1, 3, 4], [0, 2, 3, 4]]
    for panel in report["panels"]:
        radius = F(panel["radius"])
        assert F("0.03363437458") < radius < F("0.03363437459")
        w = list(map(F, panel["weights"]))
        c = list(map(F, panel["face_weights"]))
        assert sum(w) == sum(c) == 1 and min(w + c) >= 0
        residuals = []
        for i, centre in zip(panel["runs"], report["printed"], strict=True):
            row = [F(original[f"run_{i}"][task]) for task in report["tasks"]]
            actual = sum(a * b for a, b in zip(row, w, strict=True))
            assert abs(actual - F(centre)) <= radius + F(1, 20000)
            for sign in (-1, 1):
                residuals.append([sign * (a - F(centre)) - F(1, 20000) for a in row])
        for column in zip(*residuals, strict=True):
            assert sum(a * b for a, b in zip(column, c, strict=True)) >= radius


@pytest.mark.parametrize("mode", ["run_4", "relaxed"])
def test_joint_frontier_against_transport(mode):
    rows, _ = shift["load"](None)
    panel = shift["report"]()[mode]
    y = tuple(rows[r][j] for j, r in enumerate(panel["runs"]))
    cost = F(panel["total_variation"])
    radius = cost * (F(panel["cap"]) - F(panel["floor"])) / (1 + F(panel["slope"]))
    for z in [F(0), F(1, 7), F(1, 2), F(4, 5), F(1), F(3, 2)]:
        e = z * radius

        def expand(bounds, delta=e):
            return bounds[0] - delta, bounds[1] + delta

        result = shift["solve"](rows[0], y, expand(shift["X"]), expand(shift["Y"]))
        assert result[0] == max(0, (1 - z) * cost)
