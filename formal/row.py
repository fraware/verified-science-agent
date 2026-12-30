"""Reconstruct Table 1 run 4 certificates directly from the pinned JSON bytes."""

import argparse
import json
import runpy
from fractions import Fraction as F
from pathlib import Path

HERE = Path(__file__).resolve().parent
STUDY = HERE.parent / "research" / "uncertainty" / "table1"
COLUMNS = ("eval_loss", "kl_divergence", "training_time", "inference_time")
# Independently transcribed from page 7, preserving trailing decimal places.
PRINTED = ("0.5938", "0.3473", "79.20", "0.1975")
RUN4 = "d1136a62b17bbd46ff4ff8879fc1a5a2552e56f8febf8bc02a289f05a84df56d"
START, END = "-- BEGIN GENERATED\n", "-- END GENERATED"


def data(repo=None):
    verify = runpy.run_path(str(STUDY / "verify.py"))
    hashes, _ = verify["pinned"](repo)
    if hashes[4] != RUN4:
        raise ValueError("Unexpected run 4 digest")
    html = (STUDY / "replay.html").read_text(encoding="utf-8")
    archive = json.loads(html.split(verify["START"])[1].split(verify["END"])[0])
    row = json.loads(archive["files"][4], parse_float=F, object_pairs_hook=verify["unique"])
    return [[row[t]["means"][key] for t in verify["TASKS"]] for key in COLUMNS]


def block(repo=None):
    linear = runpy.run_path(str(STUDY / "panel.py"))["linear"]
    columns = data(repo)
    lines = []
    center = list(map(F, PRINTED))
    half = [F(1, 2 * 10 ** len(s.split(".")[1])) for s in PRINTED]
    upper = [x + h for x, h in zip(center, half, strict=True)]

    def literal(x):
        return f"({x.numerator} / {x.denominator})"

    def vector(name, values):
        lines.append(f"def {name} : Four := ⟨" + ", ".join(map(literal, values)) + "⟩")

    for i, name in enumerate(("loss", "kl", "train", "infer")):
        vector(name, columns[i])
        lines.append(f"def {name}Lo : ℝ := {literal(center[i] - half[i])}")
        lines.append(f"def {name}Hi : ℝ := {literal(upper[i])}")

    # Three exact centre solutions cover all six pairs.
    for omit, name in [(1, "noKL"), (2, "noTrain"), (3, "noInfer")]:
        ids = [i for i in range(4) if i != omit]
        w = linear([[1] * 4] + [columns[i] for i in ids], [1] + [center[i] for i in ids])
        if w is None or min(w) < 0:
            raise ValueError("No nonnegative centre witness")
        vector(name, w)

    # Reconstruct the supporting plane through circle, dino and moons.
    # Lean verifies its direction on the remaining dataset and both optima.
    face = (0, 1, 3)
    plane = linear([[1, columns[2][j], columns[3][j]] for j in face], [columns[1][j] for j in face])
    if plane is None:
        raise ValueError("Singular facet")
    for name, val in zip(("offset", "slopeT", "slopeI"), plane, strict=True):
        lines.append(f"def {name} : ℝ := {literal(val)}")
    for obj, other, label in [(1, 3, "K"), (3, 1, "I")]:
        mat = [[1] * 3] + [[columns[i][j] for j in face] for i in (2, other)]
        w = linear(mat, [1, upper[2], upper[other]])
        if w is None or min(w) < 0:
            raise ValueError("Infeasible facet witness")
        w.insert(2, F(0))
        vector("at" + label, w)
        val = sum(a * b for a, b in zip(w, columns[obj], strict=True))
        lines.append(f"def min{label} : ℝ := {literal(val)}")
    # Exact affine dependence of the four metric vectors on this archive.
    coeff = linear([[1, *v[:3]] for v in zip(*columns, strict=True)], columns[3])
    if coeff is None or not (coeff[1] > 0 > coeff[2] and coeff[3] < 0):
        raise ValueError("Unexpected affine dependence")
    for name, val in zip(("intercept", "coefL", "coefK", "coefT"), coeff, strict=True):
        lines.append(f"def {name} : ℝ := {literal(val)}")
    w = linear([[1] * 4, *columns[:3]], [1, center[0] - half[0], upper[1], upper[2]])
    if w is None or min(w) < 0:
        raise ValueError("Extremal corner is unreachable")
    vector("atFull", w)
    val = sum(a * b for a, b in zip(w, columns[3], strict=True))
    lines.append(f"def fullI : ℝ := {literal(val)}")
    for label, ids, targets in [
        ("Triple", face, [(1, upper[1]), (3, upper[3])]),
        ("Panel", range(4), [(0, center[0] - half[0]), (1, upper[1]), (3, upper[3])]),
    ]:
        mat = [[1] * len(ids)] + [[columns[i][j] for j in ids] for i, _ in targets]
        w = linear(mat, [1] + [v for _, v in targets])
        if w is None or min(w) < 0:
            raise ValueError("Unreachable training endpoint")
        if label == "Triple":
            w.insert(2, F(0))
        vector("train" + label, w)
        extra = sum(a * b for a, b in zip(w, columns[2], strict=True)) - upper[2]
        lines.append(f"def extra{label} : ℝ := {literal(extra)}")
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    parser.add_argument("--source", type=Path)
    args = parser.parse_args()
    path = HERE / "Row.lean"
    before, rest = path.read_text(encoding="utf-8").split(START)
    original, after = rest.split(END)
    expected = block(args.source)
    if args.write:
        path.write_text(before + START + expected + END + after, encoding="utf-8")
    elif original != expected:
        raise SystemExit("Run 4 inputs or witnesses have changed")
