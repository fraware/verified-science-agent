"""Cross-check the real-weight proof against the exact minimax solver."""

import itertools
import re
import runpy
from fractions import Fraction as F
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ROW = runpy.run_path(str(ROOT / "formal/row.py"))
SOLVE = runpy.run_path(str(ROOT / "research/uncertainty/table1/panel.py"))["solve"]


def test_all_metric_subsets():
    columns = ROW["data"]()
    # Independent transcription in metric order, in seconds for the time columns.
    bounds = [
        (F(a), F(b))
        for a, b in [
            ("0.59375", "0.59385"),
            ("0.34725", "0.34735"),
            ("79.195", "79.205"),
            ("0.19745", "0.19755"),
        ]
    ]
    failures = []
    for size in range(1, 5):
        for subset in itertools.combinations(range(4), size):
            result = SOLVE([columns[i] for i in subset], [bounds[i] for i in subset])
            if F(result["signed_gap"]) > 0:
                failures.append(subset)
    assert failures == [(1, 2, 3), (0, 1, 2, 3)]


def test_source_and_simple_separation():
    source = (ROOT / "formal/Row.lean").read_text(encoding="utf-8")
    assert source.split(ROW["START"])[1].split(ROW["END"])[0] == ROW["block"]()
    _, kl, train, infer = ROW["data"]()
    scores = [k + F("0.19") * t + 80 * i for k, t, i in zip(kl, train, infer, strict=True)]
    assert min(scores) > F("31.20928")
    assert F("0.34735") + F("0.19") * F("79.205") + 80 * F("0.19755") == F("31.20030")
    for name, value in [("minK", "0.40888263949840786"), ("minI", "0.19836158667478906")]:
        match = re.search(rf"def {name} : ℝ := \((\d+) / (\d+)\)", source)
        assert match
        assert abs(F(int(match[1]), int(match[2])) - F(value)) < F(1, 10**16)


def test_inference_window():
    """Reoptimize at and one picosecond below both exact thresholds."""
    columns = ROW["data"]()
    source = (ROOT / "formal/Row.lean").read_text(encoding="utf-8")

    def scalar(name):
        match = re.search(rf"def {name} : ℝ := \((\d+) / (\d+)\)", source)
        assert match
        return F(int(match[1]), int(match[2]))

    lo, hi = scalar("minI"), scalar("fullI")
    assert F("0.19836158667") < lo < F("0.19836158668")
    assert F("0.19872092948") < hi < F("0.19872092949")
    tick = F(1, 10**12)
    for cap, expected in [
        (lo - tick, [(1, 2, 3), (0, 1, 2, 3)]),
        (lo, [(0, 1, 2, 3)]),
        (F("0.19855"), [(0, 1, 2, 3)]),
        (hi - tick, [(0, 1, 2, 3)]),
        (hi, []),
    ]:
        bounds = [
            (F("0.59375"), F("0.59385")),
            (F("0.34725"), F("0.34735")),
            (F("79.195"), F("79.205")),
            (F("0.19745"), cap),
        ]
        failed = []
        for size in (3, 4):
            for subset in itertools.combinations(range(4), size):
                result = SOLVE([columns[i] for i in subset], [bounds[i] for i in subset])
                if F(result["signed_gap"]) > 0:
                    failed.append(subset)
        assert failed == expected
