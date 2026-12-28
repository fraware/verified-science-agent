"""Portable, provider-neutral trials and offline scoring. This program makes no model calls."""

import argparse
import json
from pathlib import Path

from prepare import digest
from score import INPUT, MODELS
from score import score as validate_votes


def trials(path):
    raw = path.read_bytes()
    if digest(raw) != INPUT:
        raise ValueError("Unexpected input bytes")
    requests = {}
    for i, case in enumerate(json.loads(raw)):
        for positive, choices in (
            ("A", "A = supported, B = refuted"),
            ("B", "A = refuted, B = supported"),
        ):
            for j, table in enumerate([*case["tables"], "[withheld]"]):
                prompt = dict(
                    system="Judge the scientific claim using the table. Give one letter only.",
                    user=f"Claim: {case['claim']}\nTable:\n{table}\n{choices}.",
                )
                token = digest(json.dumps(prompt, sort_keys=True).encode())
                if token in requests:
                    raise ValueError("Repeated prompt")
                requests[token] = (prompt, i, positive, j)
    if len(requests) != 192:
        raise ValueError("Incomplete panel")
    return requests


def score(requests, responses):
    """Count all scheduled trials. Malformed completions and refusals fail strict scoring."""
    raw_key = Path(__file__).with_name("results").joinpath("key.json").read_bytes()
    if digest(raw_key) != "0c786946c1692967e3330c87f73bae608394bf8ee1d137dcf908e9d636ee9763":
        raise ValueError("Unexpected key")
    labels = json.loads(raw_key)
    indexed = {}
    for row in responses:
        token = row["id"]
        if token not in requests or token in indexed or not isinstance(row["response"], str):
            raise ValueError("Unexpected or duplicate response")
        indexed[token] = row["response"].strip()
    if indexed.keys() != requests.keys():
        raise ValueError("Missing trials")
    votes = {}
    for token, (_, i, positive, j) in requests.items():
        value = indexed[token]
        votes[i, positive, j] = (value == positive) if value in ("A", "B") else None
    results = {}
    for group, indices in [
        ("full", range(32)),
        ("self_contained", [i for i, x in enumerate(labels) if x["context"] == "no"]),
        (
            "unmarked",
            [i for i, x in enumerate(labels) if x["context"] == "no" and not x["residual_markup"]],
        ),
    ]:
        valid = changed = stable = valid_controls = support_controls = 0
        pairs = dict(A=0, B=0)
        correct = dict(A=0, B=0)
        for i in indices:
            success = True
            for j in (0, 1):
                expected = labels[i]["supported"] == j + 1
                a, b = (votes[i, k, j] for k in "AB")
                if a is not None and b is not None:
                    valid += 1
                    changed += a != b
                success &= a == b == expected
            stable += success
            for k in "AB":
                control = votes[i, k, 2]
                valid_controls += control is not None
                support_controls += control is True
                n = sum(votes[i, k, j] == (labels[i]["supported"] == j + 1) for j in (0, 1))
                pairs[k] += n == 2
                correct[k] += n
        results[group] = dict(
            papers=len(indices),
            both_mappings_correct=stable,
            correct_pairs=pairs,
            correct_tables=correct,
            table_label_sensitive=changed,
            comparable_tables=valid,
            valid_controls=valid_controls,
            support_controls=support_controls,
            invalid=sum(votes[i, k, j] is None for i in indices for k in "AB" for j in range(3)),
        )
    return results


def replay(requests, path):
    lines = path.read_text().splitlines()
    weights = json.loads(lines[0])["modelHash"]
    model = next((k for k, v in MODELS.items() if v == weights), None)
    if not model:
        raise ValueError("Unregistered local model")
    validate_votes(
        path,
        model,
        json.loads(Path(__file__).with_name("results").joinpath("key.json").read_bytes()),
    )
    records = [json.loads(line) for line in lines[1:]]
    return score(
        requests,
        [
            dict(id=t, response=records[2 * i + int(k == "B")]["votes"][j])
            for t, (_, i, k, j) in requests.items()
        ],
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inputs", type=Path)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--export", type=Path)
    group.add_argument("--responses", type=Path)
    group.add_argument("--replay", type=Path)
    args = parser.parse_args()
    panel = trials(args.inputs)
    if args.export:
        with args.export.open("x", encoding="utf-8") as f:
            for token in sorted(panel):
                print(json.dumps({"id": token, **panel[token][0]}, ensure_ascii=False), file=f)
    elif args.replay:
        print(json.dumps(replay(panel, args.replay), indent=2))
    else:
        run = json.loads(args.responses.read_bytes())
        metadata = {
            key: run[key] for key in ("provider", "model_snapshot", "settings", "date", "operator")
        }
        if not all(metadata.values()):
            raise ValueError("Missing run provenance")
        print(json.dumps(dict(**metadata, results=score(panel, run["rows"])), indent=2))
