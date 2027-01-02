"""Replay the eleven-label sweep and the nine-label rational record offline."""
from hashlib import sha256
from pathlib import Path
from random import Random
import json
import runpy


def main():
    here = Path(__file__).resolve().parent
    source = here.parent / "uncertainty"
    drafts = json.loads((here / "experiments.json").read_text(encoding="utf-8"))
    for name, item in drafts.items():
        if sha256("".join(item["lines"]).encode()).hexdigest() != item["sha256"]:
            raise ValueError(f"archive mismatch in {name}")
    nine = runpy.run_path(str(source / "frontier.py"))
    record = []
    for k in range(4, 39):
        p = nine["parameters"](k)[0]
        if nine["upper"](k) != p:
            raise ValueError(f"dual mismatch at {k}")
        if k <= 5:
            nine["audit_small"](k)
        else:
            nine["band"](k)
        record.append(f"{k} {p}\n")
    if record != drafts["replay.log"]["lines"]:
        raise ValueError("nine-label replay differs from the January 1 record")
    print("Nine labels: all 35 entries match the archived replay.", flush=True)

    ladder = runpy.run_path(str(source / "ladder.py"))["Ladder"]
    count = 0
    for k in range(168, 462):
        game = ladder(5, k)
        for row in game.rows:
            game.audit(row, game.build(row, Random(k)))
            count += 1
    print(f"Eleven labels: 294 budgets, {count} row checks, one seed per budget.")


if __name__ == "__main__":
    main()
