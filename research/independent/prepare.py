"""Fetch the pinned public SciClaimEval development release and prepare paired inputs."""

import argparse
import hashlib
import json
import re
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

REV = "55ec80b427d9b4eaff8ed9b537a1ea6cb5d665d7"
URL = f"https://huggingface.co/datasets/alabnii/sciclaimeval-shared-task/resolve/{REV}/data/"
FILES = {
    "dev_task1_release.json": "cbf0db967f285875b7b283ed56f4fed93bf4627f84d8e7f3c39489bc56f289ab",
    "dev_task2_release.json": "9042ff2108692104b69f6d5ce32fb5ebc603f8cf462475f8348b4437fd52e5f8",
}
SEEN = {"2403.19137", "2201.10328"}


def digest(b):
    return hashlib.sha256(b).hexdigest()


def fetch(root, name):
    path = root / name
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        data = subprocess.check_output(
            ["curl", "-fsSL", "--max-time", "60", "--retry", "2", URL + name]
        )
        json.loads(data)
        path.write_bytes(data)
    raw = path.read_bytes()
    if name in FILES and digest(raw) != FILES[name]:
        raise ValueError(f"{name} has changed")
    return json.loads(raw)


def reserve(pid):
    return pid not in SEEN and int(digest(("vsa-reserve-01:" + pid).encode()), 16) % 5 == 0


def pool(root):
    pairs = fetch(root, "dev_task2_release.json")
    return sorted(
        [
            p
            for p in pairs
            if p["evi_type"] == "table" and p["paper_id"] not in SEEN and not reserve(p["paper_id"])
        ],
        key=lambda p: digest(p["sample_id"].encode()),
    )


def filename(pair, index):
    stem = Path(pair[f"evidence_id_{index}"]).stem
    if not re.fullmatch("val_tab_[0-9]+", stem):
        raise ValueError(stem)
    return f"tables_json/dev/{stem}.json"


def table(data):
    rows = [data["table_column_names"], *data["table_content_values"]]
    return "\n".join(
        " | ".join(re.sub(r"\[(?:BOLD|ITALIC)\]", "", str(c)).strip() for c in row) for row in rows
    )


def prepare(root):
    used = set()
    trials = []
    for p in pool(root):
        if p["paper_id"] in used:
            continue
        paths = [filename(p, i) for i in (1, 2)]
        values = [table(fetch(root, path)) for path in paths]
        if values[0] == values[1] or max(map(len, values)) > 1800:
            continue
        used.add(p["paper_id"])
        trials.append(
            dict(
                id=p["sample_id"],
                paper=p["paper_id"],
                claim=p["claim"],
                tables=values,
                hashes=[digest((root / path).read_bytes()) for path in paths],
            )
        )
        if len(trials) == 32:
            break
    if len(trials) != 32:
        raise ValueError("Insufficient independent papers")
    (root / "inputs.json").write_text(json.dumps(trials, ensure_ascii=False), encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("data", type=Path)
    args = parser.parse_args()
    with ThreadPoolExecutor(5) as executor:
        list(
            executor.map(
                lambda name: fetch(args.data, name),
                [filename(p, i) for p in pool(args.data)[:80] for i in (1, 2)],
            )
        )
    prepare(args.data)
