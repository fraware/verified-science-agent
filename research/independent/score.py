"""Bind blinded responses to source tables, then score both answer mappings."""

import argparse
import json
import re
from pathlib import Path

from prepare import SEEN, digest, fetch, reserve

INPUT = "d79821ef11ec3ae96a981042dfa572808f7b5c0b3663ccaa3a3fe8c6a84fc7a9"
MODELS = {
    "qwen3-0.6b": "ac2d97712095a558e31573f62f466a3f9d93990898b0ec79d7c974c1780d524a",
    "qwen3-1.7b": "b139949c5bd74937ad8ed8c8cf3d9ffb1e99c866c823204dc42c0d91fa181897",
}


def key(root):
    """Check that paired and single-evidence tasks agree on each verdict."""
    raw = (root / "inputs.json").read_bytes()
    if digest(raw) != INPUT:
        raise ValueError("Unexpected input manifest")
    singles = {s["evi_path"]: s for s in fetch(root, "dev_task1_release.json")}
    pairs = {p["sample_id"]: p for p in fetch(root, "dev_task2_release.json")}
    answers = []
    for item in json.loads(raw):
        pair = pairs[item["id"]]
        for field in ("evidence_id_1", "evidence_id_2"):
            s = singles[pair[field]]
            label = "Supported" if pair["label"] == field else "Refuted"
            if (
                item["paper"] != s["paper_id"]
                or item["claim"] != s["claim"]
                or s["label"] != label
                or pair["label"] not in ("evidence_id_1", "evidence_id_2")
            ):
                raise ValueError(item["id"])
        answers.append(
            dict(
                id=item["id"],
                paper=item["paper"],
                hashes=item["hashes"],
                context=s["use_context"],
                residual_markup=any(re.search(r"\[/?[A-Z_]{2,20}\]", t) for t in item["tables"]),
                operation=s["operation"],
                supported=int(pair["label"][-1]),
            )
        )
    return answers


def score(path, model, gold, *, subset="full"):
    """Treat the paper as the unit, with six dependent decisions each."""
    if subset not in ("full", "self_contained", "unmarked"):
        raise ValueError("Unknown subset")
    header, *rows = [json.loads(line) for line in path.read_text().splitlines()]
    if header != dict(inputHash=INPUT, modelHash=MODELS[model]) or len(rows) != 64:
        raise ValueError("Incomplete or unexpected run")
    if (
        len(gold) != 32
        or len({x["id"] for x in gold}) != 32
        or len({x["paper"] for x in gold}) != 32
        or any(reserve(x["paper"]) or x["paper"] in SEEN for x in gold)
    ):
        raise ValueError("Invalid sample")
    result = {
        "papers": 0,
        "both_mappings_correct": 0,
        "table_label_sensitive": 0,
        "withheld_label_sensitive": 0,
    }
    for letter in "AB":
        result[letter] = dict(
            correct_tables=0,
            correct_pairs=0,
            reversed_pairs=0,
            both_supported=0,
            both_refuted=0,
            withheld_supported=0,
        )
    for i, item in enumerate(gold):
        if subset != "full" and item["context"] != "no":
            continue
        if subset == "unmarked" and item["residual_markup"]:
            continue
        result["papers"] += 1
        predictions = []
        if item["supported"] not in (1, 2):
            raise ValueError("Missing supported table")
        for j, letter in enumerate("AB"):
            row = rows[2 * i + j]
            votes = row["votes"]
            if (
                row["positive"] != letter
                or any(row[k] != item[k] for k in ("id", "paper", "hashes"))
                or not isinstance(votes, list)
                or len(votes) != 3
                or not all(v in ("A", "B") for v in votes)
            ):
                raise ValueError(f"Bad response at {i}/{letter}")
            first, second, control = [v == letter for v in votes]
            predictions.append((first, second, control))
            hits = int(first == (item["supported"] == 1)) + int(second == (item["supported"] == 2))
            counts = result[letter]
            counts["correct_tables"] += hits
            counts["withheld_supported"] += control
            category = (
                "correct_pairs"
                if hits == 2
                else "reversed_pairs"
                if hits == 0
                else "both_supported"
                if first
                else "both_refuted"
            )
            counts[category] += 1
        diff = [x != y for x, y in zip(*predictions, strict=True)]
        result["table_label_sensitive"] += sum(diff[:2])
        result["withheld_label_sensitive"] += diff[2]
        result["both_mappings_correct"] += int(not any(diff[:2]) and hits == 2)
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("data", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    gold = key(args.data)
    totals = {
        m: {
            k: score(args.out / (m + ".jsonl"), m, gold, subset=k)
            for k in ("full", "self_contained", "unmarked")
        }
        for m in MODELS
    }
    for filename, values in [("key", gold), ("scores", totals)]:
        (args.out / (filename + ".json")).write_text(json.dumps(values, indent=2) + "\n")
