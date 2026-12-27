"""Rebuild independent arithmetic controls and a citation-only null baseline.

Inputs are read from pinned upstream git objects. No retrieved code is executed.
"""

from __future__ import annotations

import argparse
import collections
import json
import re
import subprocess
from pathlib import Path

from vsa.support import VERSION, evaluate

FIN = "0f16e2867befa6840783e58be38c9efb9229d742"
TAB = "2ab782ba42b5808076ac91fec846473aa5315a79"
AI = "22eb79b747d6df6cef821d495b5e99996c9771ee"
ROOT = Path(__file__).resolve().parents[1] / "examples" / "support"


def git(path: Path, *args: str) -> str:
    return subprocess.check_output(["git", "-C", str(path), *args]).decode("utf-8")


def read(path: Path, rev: str, file: str):
    return json.loads(git(path, "show", f"{rev}:{file}"))


def finqa(repo: Path) -> dict:
    """Score official held-out single greater-than programs, with answers separated."""
    out = {}
    seen = set()
    for split in ("dev", "test"):
        source = f"dataset/{split}.json"
        data = read(repo, FIN, source)
        evidence, claims, gold = [], [], {}
        for row in data:
            qa = row["qa"]
            if not qa["program"].startswith("greater("):
                continue
            match = re.fullmatch(r"greater\(([-.0-9]+), ([-.0-9]+)\)", qa["program"])
            if not match or qa["answer"] not in ("yes", "no"):
                raise ValueError(f"unhandled control {row['id']}")
            key = row["id"]
            if key in seen:
                raise ValueError("duplicate FinQA item")
            seen.add(key)
            gold[key] = qa["answer"]
            common = dict(id=key, scope=key, metric="FinQA operand", unit="as supplied")
            evidence.append(
                dict(
                    **common,
                    locator=key,
                    values=dict(left=match[1], right=match[2]),
                    url=f"https://github.com/czyssrs/FinQA/blob/{FIN}/{source}",
                )
            )
            claims.append(
                dict(**common, source=key, operator="higher", candidate="left", reference="right")
            )
        doc = dict(schema=VERSION, evidence=evidence, claims=claims)
        audit = evaluate(doc)
        results = collections.Counter()
        for result in audit["results"]:
            results[gold[result["id"]] + "/" + result["status"]] += 1
        out[split] = {
            "total": len(data),
            "selected": len(gold),
            "answer/status": dict(results),
            "input_sha256": audit["input_sha256"],
        }
    return out


def tabfact(repo: Path) -> dict:
    """Measure the null rule that treats any table reference as support."""
    splits = [set(read(repo, TAB, f"data/{s}_id.json")) for s in ("train", "val", "test")]
    test = splits[-1]
    if test.intersection(splits[0] | splits[1]):
        raise ValueError("table split overlap")
    tables = set(git(repo, "ls-tree", "--name-only", TAB + ":data/all_csv").splitlines())
    if not test <= tables:
        raise ValueError("missing table")
    counts = collections.Counter()
    seen = set()
    for channel in (1, 2):
        data = read(repo, TAB, f"collected_data/r{channel}_training_all.json")
        for key in test.intersection(data):
            seen.add(key)
            texts, labels, _ = data[key]
            if len(texts) != len(labels) or not set(labels) <= {0, 1}:
                raise ValueError("malformed TabFact entries")
            counts.update(labels)
    if seen != test:
        raise ValueError("uncovered tables")
    return {
        "tables": len(test),
        "annotation_rows": counts.total(),
        "entailed": counts[1],
        "refuted": counts[0],
    }


def papers(repo: Path) -> dict:
    """Compare every selected table value with archived means at printed precision."""
    from decimal import Decimal

    doc = json.loads((ROOT / "papers.json").read_text(encoding="utf-8"))
    by_scope = {e["scope"]: e["values"] for e in doc["evidence"]}
    diffusion = "example_papers/adaptive_dual_scale_denoising"
    grok = "example_papers/data_augmentation_grokking"
    result = {}
    for run in (0, 4, 5):
        row = read(repo, AI, f"{diffusion}/run_{run}/final_info.json")
        title = "Baseline" if run == 0 else "Improved network"
        observed = {k.title(): str(v["means"]["kl_divergence"]) for k, v in row.items()}
        result[f"diffusion_run_{run}"] = {
            "means": observed,
            "matches": sum(
                Decimal(x).quantize(Decimal("0.001")) == Decimal(by_scope[k][title])
                for k, x in observed.items()
            ),
        }
    result["steps_matches"] = 0
    for run, label in enumerate(
        ["Baseline", "Reversal", "Negation", "Combined 15%", "Combined 30%"]
    ):
        row = read(repo, AI, f"{grok}/run_{run}/final_info.json")
        for col, key in zip(
            ("Addition", "Subtraction", "Division"),
            ("x_plus_y", "x_minus_y", "x_div_y"),
            strict=True,
        ):
            values = row[key]["final_info_dict"]["step_val_acc_99"]
            result["steps_matches"] += int(
                round(sum(values) / len(values)) == int(by_scope[col][label])
            )
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("finqa", "tabfact", "papers"):
        parser.add_argument("--" + name, type=Path, required=True)
    args = parser.parse_args()
    print(
        json.dumps(
            {
                "finqa": finqa(args.finqa),
                "tabfact": tabfact(args.tabfact),
                "papers": papers(args.papers),
            },
            indent=2,
            sort_keys=True,
        )
    )
