"""Cross-check the archive ledger via pairwise squared differences and decimal arithmetic."""

import argparse
import csv
import hashlib
import json
import subprocess
from collections import Counter
from decimal import Decimal, localcontext
from itertools import combinations
from pathlib import Path

REVISION = "22eb79b747d6df6cef821d495b5e99996c9771ee"


def close(x, y):
    return abs(x - y) <= max(Decimal("1e-14"), Decimal("1e-8") * max(abs(x), abs(y)))


def check(values, actual, row):
    if len(values) != int(row["n"]):
        raise ValueError("Vector length mismatch")
    if not values:
        if actual is not None or row["archived"]:
            raise ValueError("Unexpected empty estimate")
        return "missing_or_invalid"
    if not isinstance(actual, Decimal):
        if not isinstance(actual, dict) or row["field"] != "style_consistency_scores":
            raise ValueError("Unexpected data type")
        return "missing_or_invalid"
    if actual != Decimal(row["archived"]):
        raise ValueError("Archived value changed")
    n = Decimal(len(values))
    if n == 1:
        if actual != 0:
            raise ValueError("Unexpected singleton")
        return "singleton"
    # Sum over unordered pairs is n times the centered sum of squares.
    d = sum(((a - b) ** 2 for a, b in combinations(values, 2)), Decimal(0))
    sample = (d / (n * n * (n - 1))).sqrt()
    if not close(sample, Decimal(row["sample_sem"])):
        raise ValueError("Sample SEM mismatch")
    if not d and not actual:
        return "constant"
    fits = [
        label
        for label, value in (
            ("population_over_n", d.sqrt() / (n * n)),
            ("population_over_root_n", d.sqrt() / (n * n.sqrt())),
            ("sample_sem", sample),
        )
        if close(value, actual)
    ]
    if len(fits) != 1:
        raise ValueError("Indeterminate result")
    return fits[0]


def verify(repo, results):
    with (results / "archives.csv").open() as f:
        inventory = list(csv.DictReader(f))
    with (results / "fields.csv").open() as f:
        rows = list(csv.DictReader(f))
    fields = {(r["paper"], r["run"], r["task"], r["field"]): r for r in rows}
    if len(fields) != len(rows):
        raise ValueError("Duplicate field")
    paths = set(
        subprocess.check_output(
            ["git", "-C", str(repo), "ls-tree", "-r", "--name-only", REVISION, "example_papers"]
        )
        .decode()
        .splitlines()
    )
    expected = {
        s
        for s in paths
        if len(s.split("/")) == 4
        and s.endswith("/final_info.json")
        and s.split("/")[-2].startswith("run_")
    }
    seen = set()
    counts = Counter()
    unique = Counter()
    by_run = Counter()
    for entry in inventory:
        p, r = entry["paper"], entry["run"]
        path = f"example_papers/{p}/{r}/final_info.json"
        expected.remove(path)
        raw = subprocess.check_output(["git", "-C", str(repo), "show", REVISION + ":" + path])
        sha = hashlib.sha256(raw).hexdigest()
        if sha != entry["sha256"]:
            raise ValueError(path)
        data = json.loads(raw, parse_int=Decimal, parse_float=Decimal)
        n = 0
        for task, block in data.items():
            for field, estimate in block.get("stderrs", {}).items():
                row = fields.pop((p, r, task, field))
                values = block["final_info_dict"][field.removesuffix("_stderr")]
                label = check(values, estimate, row)
                if label != row["formula"]:
                    raise ValueError((p, r, task, field))
                counts[label] += 1
                if sha not in seen:
                    unique[label] += 1
                if label == "population_over_n":
                    by_run[r] += 1
                n += 1
        if n != int(entry["fields"]):
            raise ValueError("Inconsistent archive total")
        seen.add(sha)
    if expected or fields:
        raise ValueError("Incomplete coverage")
    return dict(counts=counts, unique_files=len(seen), unique_counts=unique, over_n_by_run=by_run)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("repo", type=Path)
    parser.add_argument("results", type=Path)
    args = parser.parse_args()
    with localcontext() as context:
        context.prec = 60
        print(json.dumps(verify(args.repo, args.results), sort_keys=True, indent=2))
