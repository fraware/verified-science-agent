"""Cross-check exact primal witnesses and supporting bounds without using the solver."""

import json
import random
import runpy
from fractions import Fraction as F
from pathlib import Path

import pytest

from vsa.affine import certificates, interval
from vsa.baselines import aggregate

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "research"


def verify(panel, names, answer):
    runs = panel["runs"]
    ref = runs[panel["reference"]]
    left, r = interval(panel["printed_reference"])
    a, b = interval(panel["printed_candidate"])
    points = [(F(ref[k]), F(runs[n][k])) for k in ref for n in names]
    if "reference_hull" in answer:
        xs = [x for x, _ in points]
        assert list(map(F, answer["reference_hull"])) == [min(xs), max(xs)]
        assert (max(xs) < left or min(xs) > r) and not answer["feasible"]
        return
    for side, sign in [("lower", 1), ("upper", -1)]:
        end = answer[side]
        x, y, m, c = (F(end[k]) for k in ("reference", "value", "slope", "intercept"))
        weights = end["weights"]
        assert 1 <= len(weights) <= 2
        assert all(w["run"] in names and F(w["weight"]) > 0 for w in weights)
        assert sum(F(w["weight"]) for w in weights) == 1
        assert x == sum(F(w["weight"]) * F(ref[w["task"]]) for w in weights)
        assert y == sum(F(w["weight"]) * F(runs[w["run"]][w["task"]]) for w in weights)
        assert left <= x <= r
        assert all(sign * (v - m * u - c) >= 0 for u, v in points)
        assert sign * y == min(sign * (m * u + c) for u in (left, r))
    lo, hi = F(answer["lower"]["value"]), F(answer["upper"]["value"])
    assert lo <= hi
    if answer["feasible"]:
        t = F(answer["upper_share"])
        assert 0 <= t <= 1 and a <= (1 - t) * lo + t * hi <= b
    else:
        assert answer["upper_share"] is None and (hi < a or lo > b)


def test_archive_and_exact_distance():
    panel = json.loads((DATA / "uncertainty/trace/aggregate.json").read_bytes())
    result = certificates(panel)["convex_mixtures_including_reference"]
    verify(panel, panel["runs"], result)
    assert not result["feasible"]
    lower = result["lower"]
    assert F(lower["value"]) > F("0.39174267")
    m, c = map(F, (lower["slope"], lower["intercept"]))
    radius = (F(lower["value"]) - F("0.34735")) / (1 + m)
    assert F("0.02135016622568563") < radius < F("0.02135016622568564")
    assert m * (F("0.44085") - radius) + c == F("0.34735") + radius


def test_random_panels_and_degeneracies():
    rng = random.Random(874)
    for i in range(120):
        size = i % 5 + 1
        runs = {n: {str(j): str(rng.randint(1, 5)) for j in range(size)} for n in "ABC"}
        panel = dict(
            schema="vsa.aggregate.v1",
            reference="A",
            printed_reference=str(i % 6 + 1),
            printed_candidate=str(i % 4 + 1),
            runs=runs,
        )
        result = certificates(panel)
        other = aggregate(panel)["candidates"]
        for n, fixed in result["fixed"].items():
            verify(panel, [n], fixed)
            assert fixed["feasible"] == other[n]["common_weights_feasible"]
        verify(panel, runs, result["convex_mixtures_including_reference"])
        panel["runs"] = {
            n: dict(reversed(list(row.items()))) for n, row in reversed(list(runs.items()))
        }
        assert certificates(panel) == result


def test_development_ledger():
    root = DATA / "independent"
    summary, queries, errors = runpy.run_path(str(root / "failures.py"))["analyze"]()
    assert summary == json.loads((root / "failure_summary.json").read_bytes())
    assert len(queries) == 221 and len(errors) == 1329


def test_frozen_controls():
    root = DATA / "discovery"
    audit = runpy.run_path(str(root / "audit.py"))
    assert audit["manifest"]() == json.loads((root / "freeze.json").read_bytes())
    papers = [
        dict(
            id=str(i),
            group=str(i % 3),
            pdf_sha256=f"{i:064x}",
            tables={
                "T": dict(
                    page=1,
                    printed=dict(A="2.00", B="3.00", C="2.00"),
                    runs=dict(A=dict(x="1", y="3"), B=dict(x="2", y="4"), C=dict(x="1", y="3")),
                )
            },
        )
        for i in range(30)
    ]
    screen = audit["screen"]
    assert not any(p["flagged"] for p in screen(papers))
    papers[0]["tables"]["T"]["printed"]["B"] = "2.00"
    result = screen(papers)
    assert sum(p["flagged"] for p in result) == 1
    assert [p["certificate"]["feasible"] for p in result[0]["pairs"]] == [False, True, False]
    with pytest.raises(ValueError):
        screen(papers[:-1])
    with pytest.raises(ValueError):
        screen(papers[1:] + papers[1:2])
    with pytest.raises(ValueError):
        json.loads('{"x":1,"x":2}', object_pairs_hook=audit["unique"])
