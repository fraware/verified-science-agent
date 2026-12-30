"""Rebuild the run 4 rational smoke test from pinned data, without solver calls."""
import argparse
from fractions import Fraction as Q
from pathlib import Path
import runpy

HERE = Path(__file__).parent
START = "-- BEGIN COMPILER FIXTURE\n"
END = "-- END COMPILER FIXTURE"


def fixture():
    generator = runpy.run_path(str(HERE / "row.py"))
    values = generator["data"]()

    def literal(q):
        return f"({q.numerator}/{q.denominator})"

    def row(label, a, b, delta=""):
        coeff = ", ".join(map(literal, a))
        return f"  ⟨{label}, fun i => ([{coeff}] : List ℚ)[i]?.getD 0, fun {('p' if delta else '_')} => {literal(b)}{delta}⟩"

    rows = [row("∅", [1,1,1], 1)]
    for i in range(3):
        rows.append(row("∅", [-int(i == j) for j in range(3)], 0))
    for j, (v, text) in enumerate(zip(values, generator["PRINTED"], strict=True)):
        half = Q(1,2*10**len(text.split(".")[1]))
        a = [x-v[-1] for x in v[:-1]]
        rows.append(row("{"+str(j)+"}", a, Q(text)+half-v[-1], ["",""," + p.1"," + p.2"][j]))
        rows.append(row("{"+str(j)+"}", [-x for x in a], v[-1]-Q(text)+half))
    return "def archive : List (Row (ℚ × ℚ)) := [\n" + ",\n".join(rows) + "]\n"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    path = HERE / "Projection.lean"
    first, rest = path.read_text().split(START)
    original, last = rest.split(END)
    expected = fixture()
    if args.write:
        path.write_text(first+START+expected+END+last)
    elif original != expected:
        raise SystemExit("Executable compiler fixture differs from pinned archive")
