"""Cross-check the self-contained review against the pinned decimal ledger."""

import json
import runpy
from fractions import Fraction
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1] / "research" / "uncertainty"
review = runpy.run_path(str(ROOT / "table1" / "verify.py"))


def test_tight_bound():
    hashes, strings = review["pinned"]()
    ledger = json.loads((ROOT / "trace" / "aggregate.json").read_bytes())
    assert len(set(hashes)) == 6
    for i, row in enumerate(strings):
        assert dict(zip(review["TASKS"], row, strict=True)) == ledger["runs"][f"run_{i}"]
    rows = [list(map(Fraction, r)) for r in strings]
    result = review["certify"](rows)
    assert Fraction(result["minimum"]) == Fraction(
        3432980517692004842648172602679, 8763356053314353000000000000000
    )
    rows[2][1] = Fraction("1.06")
    with pytest.raises(ValueError, match="supporting line"):
        review["certify"](rows)
