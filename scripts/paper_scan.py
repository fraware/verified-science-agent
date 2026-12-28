"""Rebuild ten-paper localization inventory from a pinned Git checkout."""

import hashlib
import json
import subprocess
import sys
from pathlib import Path

from vsa.locate import extract
from vsa.support import evaluate

REV = "22eb79b747d6df6cef821d495b5e99996c9771ee"
ROOT = Path(__file__).resolve().parents[1]


def scan(repo: Path) -> dict:
    doc = json.loads((ROOT / "examples/study/papers.json").read_text())
    names = {e["url"].rsplit("/", 1)[1] for e in doc["evidence"]}

    def git(*args):
        return subprocess.check_output(["git", "-C", str(repo), *args])

    pdfs = {
        s
        for s in git("ls-tree", "--name-only", REV + ":example_papers").decode().splitlines()
        if s.endswith(".pdf")
    }
    if names != pdfs or len(names) != 10:
        raise ValueError("Corpus mismatch")
    inventory = {}
    for name in sorted(names):
        path = "example_papers/" + name
        result = extract(repo / path)
        if result["sha256"] != hashlib.sha256(git("show", REV + ":" + path)).hexdigest():
            raise ValueError("Unexpected PDF content for " + name)
        inventory[name] = dict(
            sha256=result["sha256"],
            pages=result["pages"],
            regions=len(result["regions"]),
            candidates=len(result["claims"]),
            with_leads=sum(bool(c["leads"]) for c in result["claims"]),
        )
    return dict(
        revision=REV,
        pdfs=inventory,
        manual_predicates={r["id"]: r["status"] for r in evaluate(doc)["results"]},
    )


if __name__ == "__main__":
    print(json.dumps(scan(Path(sys.argv[1])), indent=2))
