"""Bind the Lean point list to the 24 original decimal tokens and check the release ledger."""

import argparse
import json
import runpy
from fractions import Fraction
from pathlib import Path

HERE = Path(__file__).resolve().parent
STUDY = HERE.parent / "research" / "uncertainty"
START = "-- BEGIN GENERATED\n"
END = "-- END GENERATED"


def block():
    verifier = runpy.run_path(str(STUDY / "table1" / "verify.py"))
    _, rows = verifier["pinned"]()
    ledger = json.loads((STUDY / "trace" / "aggregate.json").read_bytes())
    scale = 10**18
    lines = []
    for i, row in enumerate(rows):
        if dict(zip(verifier["TASKS"], row, strict=True)) != ledger["runs"][f"run_{i}"]:
            raise ValueError(f"Run {i} differs from stored ledger")
        for a, b in zip(rows[0], row, strict=True):
            x, y = Fraction(a) * scale, Fraction(b) * scale
            if x.denominator != 1 or y.denominator != 1:
                raise ValueError("Decimal precision exceeds the declared scale")
            lines.append(f"  ({x}, {y})")
    return "def archive : List Point := [\n" + ",\n".join(lines) + "]\n"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    path = HERE / "Table1.lean"
    source = path.read_text(encoding="utf-8")
    before, rest = source.split(START)
    original, after = rest.split(END)
    expected = block()
    if parser.parse_args().write:
        path.write_text(before + START + expected + END + after, encoding="utf-8")
    elif original != expected:
        raise SystemExit("Lean input block differs from the archived measurements")
