"""Small manual SciTab translation study. Compare to outside labels only after replay."""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import subprocess
from collections import Counter
from pathlib import Path

from vsa.support import VERSION, evaluate

REV = "217cfbd71ebf39ba26a0938f0d87a9fce560e0fe"
DATA = "dataset/sci_tab.json"
URL = f"https://github.com/XinyuanLu00/SciTab/blob/{REV}/{DATA}"


def translate(index: int, table: list[list[str]]) -> tuple[str, list[dict]]:
    """Manually specified table coordinates, zero indexed. No answer field is passed."""
    checks = []

    def rank(metric: str, values: list[str], candidate: int, op: str) -> str:
        key = str(index)
        common = dict(id=key, metric=metric, unit="printed value", scope=key)
        cells = {str(i): x.replace("[BOLD]", "").strip() for i, x in enumerate(values)}
        evidence = dict(**common, url=URL, locator=f"row {index}", values=cells)
        claim = dict(**common, source=key, operator=op, candidate=str(candidate), reference=None)
        result = evaluate(dict(schema=VERSION, claims=[claim], evidence=[evidence]))["results"][0]
        checks.append(dict(metric=metric, status=result["status"]))
        return result["status"]

    if index in (35, 226):
        # Exclude clean speech, which is a reference rather than a method.
        for col, metric in [(1, "WER"), (2, "DCE")]:
            rank(metric, [row[col] for row in table[:6]], 5, "minimum")
    elif index == 133:
        return "abstain: unspecified metric identity", []
    elif index == 237:
        # A rank failure under both BERT readings refutes a conjunction
        # requiring both the quoted value and highest accuracy.
        for col, metric in [(7, "BERT"), (9, "LN+BERT")]:
            rank(metric, [row[col] for row in table[1:]], 4, "maximum")
        if not all(c["status"] == "contradicted" for c in checks):
            return "abstain: BERT configuration or exact value unresolved", checks
    elif index == 537:
        rank("NYT10 F1", [row[3] for row in table], 3, "maximum")
    elif index == 551:
        return "abstain: exact percentage, not a rank", []
    elif index == 620:
        for i, name in enumerate(("EM", "F1")):
            values = [
                row[col].split("/")[i] for row in table for col in (2, 3) if row[col] != "-/-"
            ]
            rank(name, values, len(values) - 1, "maximum")
    elif index == 1153:
        # A single better-ranked cell is enough to disprove a minimum.
        for col in (1, 2):
            values = [row[k] for row in table for k in (col, col + 3)]
            rank(f"column {col}", values, len(values) - 1, "minimum")
        if not all(c["status"] == "contradicted" for c in checks):
            return "abstain: incomplete comparison set", checks
    else:
        raise ValueError(f"unmapped item {index}")
    if any(c["status"] == "contradicted" for c in checks):
        return "refutes", checks
    if checks and all(c["status"] == "supported" for c in checks):
        return "supports", checks
    return "abstain: insufficient observations", checks


def replay(repo: Path, reveal: bool = False) -> dict:
    raw = subprocess.check_output(["git", "-C", str(repo), "show", f"{REV}:{DATA}"])
    data = json.loads(raw)
    rows = []
    for i, item in enumerate(data):
        claim = item["claim"]
        if len(claim) >= 95 or not re.search(r"\b(highest|lowest)\b", claim, re.I):
            continue
        prediction, checks = translate(i, item["table_content_values"])
        rows.append(dict(index=i, id=item["id"], prediction=prediction, checks=checks))
    result = dict(
        revision=REV,
        dataset_sha256=hashlib.sha256(raw).hexdigest(),
        total=len(data),
        selected=len(rows),
        rows=rows,
    )
    if reveal:
        for row in rows:
            row["label"] = data[row["index"]]["label"]
        result["label_counts"] = dict(Counter(x["label"] for x in data))
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("repo", type=Path)
    parser.add_argument("--reveal", action="store_true")
    args = parser.parse_args()
    print(json.dumps(replay(args.repo, args.reveal), indent=2, sort_keys=True))
