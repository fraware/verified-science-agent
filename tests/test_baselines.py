"""Offline regression checks for comparator search and downstream evidence."""

import csv
import json
import math
import statistics
from fractions import Fraction
from pathlib import Path

import pytest

from vsa.baselines import aggregate, audit
from vsa.cli import main

TRACE = Path(__file__).resolve().parents[1] / "research" / "uncertainty" / "trace"


def rows(name):
    with (TRACE / name).open(encoding="utf-8") as f:
        return list(csv.DictReader(f))


def test_grid(capsys):
    path = TRACE / "grid.json"
    assert main(["baselines", str(path)]) == 0
    result = json.loads(capsys.readouterr().out)
    assert result == json.loads((TRACE / "pairs.json").read_bytes())
    assert result["compatible_count"] == 0 and result["closest_count"] == 1
    best = result["pairs"][0]
    assert (best["reference"], best["candidate"]) == ("run_3", "run_4")
    assert 0.05 < best["max_error_pp"] < 0.051
    changes = rows("changes.csv")
    assert (
        len({(r["reference"], r["candidate"], r["task"]) for r in changes}) == len(changes) == 120
    )
    truncated = {}
    for r in changes:
        x, y = Fraction(r["before"]), Fraction(r["after"])
        assert abs(float(100 * (x - y) / x) - float(r["reduction"])) < 1e-8
        assert int(r["matches_abstract"]) == 0
        # int on a fraction truncates toward zero. Keep tenths as integers.
        tenths = int(1000 * (x - y) / x)
        assert tenths != 416
        truncated.setdefault((r["reference"], r["candidate"]), {})[r["task"]] = tenths
    assert [pair for pair, d in truncated.items() if (d["line"], d["moons"]) == (368, 225)] == [
        ("run_3", "run_4")
    ]
    baseline = [r for r in changes if r["reference"] == "run_0"]
    assert len(baseline) == 20
    assert max(float(r["reduction"]) for r in baseline) == pytest.approx(15.466057468)
    assert all(float(r["reduction"]) < 0 for r in baseline if r["task"] in ("line", "moons"))


def test_ties_precision_and_validation(tmp_path):
    panel = dict(
        schema="vsa.reductions.v1",
        reductions={"x": "1.0"},
        runs={"a": {"x": "2000"}, "b": {"x": "1979"}, "c": {"x": "1979"}},
    )
    assert audit(panel)["compatible_count"] == 2
    assert audit(panel)["closest_count"] == 2
    panel["reductions"]["x"] = "1.00"
    assert audit(panel)["compatible_count"] == 0
    for row in ({"x": "0"}, {"x": "-2"}, {"x": True}, {"x": "NaN"}, {"y": "1"}, {"x": "1e50"}):
        panel["runs"]["a"] = row
        with pytest.raises(ValueError):
            audit(panel)
    p = tmp_path / "dup.json"
    p.write_text(
        '{"schema":"vsa.reductions.v1","reductions":{"x":"1","x":"2"},"runs":{"a":{"x":"1"},"b":{"x":"2"}}}'
    )
    assert main(["baselines", str(p)]) == 2


def test_publication_ledgers():
    inventory = rows("inventory.csv")
    assert len(inventory) == 10 and sum(int(r["printed_pm"]) for r in inventory) == 62
    assert [r["paper"] for r in inventory if r["stderr_key_lines"]] == ["multi_style_adapter"]
    intervals = rows("intervals.csv")
    assert len(intervals) == 20
    for r in intervals:
        trials = list(map(int, r["steps"].split("/")))
        assert len(trials) == 3 and round(statistics.mean(trials)) == int(r["centre"])
        sem = statistics.stdev(trials) / math.sqrt(3)
        assert abs(float(r["sample"]) - sem) < 1e-6
        if int(r["width"]):
            assert not r["matches"]
            assert all(
                round(k * v) != int(r["width"])
                for k in (1, 1.96, 4.30265272975)
                for v in (sem, statistics.pstdev(trials) / 3)
            )
    assert sum(int(r["width"]) > 0 for r in intervals) == 19
    tests = rows("sensitivity.csv")
    assert len(tests) == 8
    for r in tests:
        assert float(r["two_sided_permutation"]) == 0.1 and float(r["two_sided_sign_flip"]) == 0.25
    style = rows("style.csv")
    assert len(style) == 15 and sum(int(r["archive_match"]) for r in style) == 2
    assert all(not int(r["archive_match"]) for r in style if float(r["printed"]))
    results = json.loads((TRACE / "figures.json").read_bytes())
    for fig in results.values():
        assert fig["different_pixels"]["original"] == 0 and fig["different_pixels"]["sem"] > 0
    assert results["style_consistency_scores"]["different_pixels"]["zero"] > 0
    assert results["inference_speed"]["different_pixels"]["zero"] == 0
    assert results["inference_speed"]["different_pixels"]["key"] > 0


def test_table_bounds(capsys):
    path = TRACE / "aggregate.json"
    assert main(["baselines", str(path)]) == 0
    assert capsys.readouterr().out == (TRACE / "bounds.json").read_text()
    report = aggregate(json.loads(path.read_bytes()))
    assert Fraction(report["printed_reduction_pct"][0]) > Fraction("21.209")
    candidates = report["candidates"]
    assert len(candidates) == 5
    minima = []
    for row in candidates.values():
        assert row["ratio_excluded"] and not row["common_weights_feasible"]
        minima.append(float(Fraction(row["candidate_range_at_reference"][0])))
    # Independent linear programs on the original six JSON files, in run order.
    assert minima == pytest.approx(
        [0.426641224, 0.437464698, 0.407293774, 0.421451370, 0.414265640], abs=1e-8
    )


def test_weight_feasibility():
    panel = dict(
        schema="vsa.aggregate.v1",
        reference="a",
        printed_reference="2.00",
        printed_candidate="3.00",
        runs={"a": {"x": "1", "y": "3"}, "b": {"x": "2", "y": "4"}},
    )

    def result():
        return aggregate(panel)["candidates"]["b"]

    assert result()["common_weights_feasible"]
    panel["printed_candidate"] = "3.50"
    assert not result()["ratio_excluded"] and not result()["common_weights_feasible"]
    panel["runs"]["a"] = {"x": "2", "y": "2"}
    assert result()["common_weights_feasible"]
    panel["printed_reference"] = "2.01"
    assert result()["candidate_range_at_reference"] is None
    panel["runs"]["a"]["x"] = "2.005"
    panel["printed_candidate"] = "2.00"
    assert result()["common_weights_feasible"]  # closed rounding boundary
    for bad in [None, 0, "0", "-1", "1e4"]:
        with pytest.raises(ValueError):
            aggregate({**panel, "printed_candidate": bad})
    with pytest.raises(ValueError):
        aggregate({**panel, "reference": "unknown"})
