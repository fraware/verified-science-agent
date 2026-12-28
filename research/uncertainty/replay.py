"""Recompute archived standard errors from the pinned trial vectors. No upstream imports."""

import argparse
import csv
import hashlib
import json
import math
import re
import statistics
import subprocess
from collections import Counter
from pathlib import Path

REV = "22eb79b747d6df6cef821d495b5e99996c9771ee"
PATH = re.compile(r"example_papers/([\w-]+)/(run_\d+)/final_info\.json")


def classify(values, estimate):
    """Distinguish three conventions only when the observed dispersion identifies one."""
    if (
        not isinstance(values, list)
        or not values
        or any(type(v) not in (int, float) or not math.isfinite(v) for v in [*values, estimate])
    ):
        return "missing_or_invalid", None
    n = len(values)
    if n == 1:
        return "singleton", None
    sem = statistics.stdev(values) / math.sqrt(n)
    if sem == 0:
        return ("constant" if estimate == 0 else "unmatched"), sem
    sigma = statistics.pstdev(values)
    variants = {
        "sample_sem": sem,
        "population_over_root_n": sigma / math.sqrt(n),
        "population_over_n": sigma / n,
    }
    hits = [
        k for k, v in variants.items() if math.isclose(estimate, v, rel_tol=1e-8, abs_tol=1e-14)
    ]
    return (hits[0] if len(hits) == 1 else "ambiguous" if hits else "unmatched"), sem


def replay(repo, out):
    def git(*args):
        return subprocess.check_output(["git", "-C", str(repo), *args])

    rows = []
    archives = []
    for path in git("ls-tree", "-r", "--name-only", REV, "example_papers").decode().splitlines():
        m = PATH.fullmatch(path)
        if not m:
            continue
        raw = git("show", REV + ":" + path)
        paper, run = m.groups()
        start = len(rows)
        for task, block in json.loads(raw).items():
            if not isinstance(block, dict):
                continue
            for field, value in block.get("stderrs", {}).items():
                metric = field.removesuffix("_stderr")
                vector = block.get("final_info_dict", {}).get(metric)
                label, sem = classify(vector, value)
                rows.append(
                    dict(
                        paper=paper,
                        run=run,
                        task=task,
                        field=field,
                        n=len(vector) if isinstance(vector, list) else None,
                        archived=value,
                        sample_sem=None if sem is None else format(sem, ".12g"),
                        formula=label,
                    )
                )
        archives.append(
            dict(
                paper=paper,
                run=run,
                sha256=hashlib.sha256(raw).hexdigest(),
                fields=len(rows) - start,
            )
        )
    if len(archives) != 59 or len({a["paper"] for a in archives}) != 10 or not rows:
        raise ValueError("Unexpected archive inventory")
    out.mkdir(parents=True, exist_ok=True)
    for name, records in [("archives", archives), ("fields", rows)]:
        with (out / (name + ".csv")).open("w", encoding="utf-8", newline="") as stream:
            writer = csv.DictWriter(stream, fieldnames=list(records[0]), lineterminator="\n")
            writer.writeheader()
            writer.writerows(records)
    print(Counter(r["formula"] for r in rows))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("repo", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    replay(args.repo, args.out)
