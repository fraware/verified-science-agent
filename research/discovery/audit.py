"""Offline screening of an independently transcribed cohort. No model or network."""

import argparse
import hashlib
import json
import re
import sys
from itertools import combinations
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
FILES = [
    "research/discovery/audit.py",
    "research/discovery/protocol.md",
    *[f"src/vsa/{name}.py" for name in ("__init__", "version", "affine", "baselines")],
]


def digest(data):
    return hashlib.sha256(data).hexdigest()


def manifest():
    return {f: digest((ROOT / f).read_bytes()) for f in FILES}


def unique(items):
    result = {}
    for k, v in items:
        if k in result:
            raise ValueError(f"duplicate key: {k}")
        result[k] = v
    return result


def fields(obj, names):
    if not isinstance(obj, dict) or set(obj) != set(names.split()):
        raise ValueError(f"expected exactly {names}")


def label(text):
    if not isinstance(text, str) or not text.strip() or text.strip() != text or len(text) > 128:
        raise ValueError("invalid identifier")
    return text


def screen(papers):
    sys.path.insert(0, str(ROOT / "src"))
    from vsa.affine import certificates

    if not isinstance(papers, list) or len(papers) != 30:
        raise ValueError("expected 30 eligible papers")
    groups, ids, hashes = set(), set(), set()
    results = []
    for paper in papers:
        fields(paper, "id group pdf_sha256 tables")
        name = label(paper["id"])
        sha = label(paper["pdf_sha256"])
        if name in ids or sha in hashes or not re.fullmatch("[a-f0-9]{64}", sha):
            raise ValueError("invalid or duplicate paper")
        ids.add(name)
        hashes.add(sha)
        groups.add(label(paper["group"]))
        tables = paper["tables"]
        if not isinstance(tables, dict) or not tables:
            raise ValueError("missing tables")
        pairs = []
        for key, t in sorted(tables.items()):
            label(key)
            fields(t, "page printed runs")
            if type(t["page"]) is not int or t["page"] < 1:
                raise ValueError("invalid page")
            runs, printed = t["runs"], t["printed"]
            if (
                not isinstance(runs, dict)
                or not isinstance(printed, dict)
                or runs.keys() != printed.keys()
                or not 2 <= len(runs) <= 64
            ):
                raise ValueError("incomplete panel")
            for x, y in combinations(sorted(runs), 2):
                panel = dict(
                    schema="vsa.aggregate.v1",
                    reference=x,
                    printed_reference=printed[x],
                    printed_candidate=printed[y],
                    runs={x: runs[x], y: runs[y]},
                )
                cert = certificates(panel)["fixed"][y]
                pairs.append(
                    dict(table=key, page=t["page"], reference=x, candidate=y, certificate=cert)
                )
        results.append(
            dict(
                id=name,
                pdf_sha256=sha,
                flagged=any(not p["certificate"]["feasible"] for p in pairs),
                pairs=pairs,
            )
        )
    if len(groups) < 3:
        raise ValueError("insufficient independent groups")
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--check", action="store_true")
    mode.add_argument("--cohort", type=Path)
    args = parser.parse_args()
    lock = (HERE / "freeze.json").read_bytes()
    if manifest() != json.loads(lock, object_pairs_hook=unique):
        parser.error("protocol or implementation differs from freeze")
    if args.check:
        print(digest(lock))
        return
    if sys.version_info[:2] != (3, 12):
        parser.error("use Python 3.12 for the study")
    raw = args.cohort.read_bytes()
    results = screen(json.loads(raw, object_pairs_hook=unique))
    print(
        json.dumps(
            dict(
                schema="vsa.screen.v1",
                freeze=digest(lock),
                cohort=digest(raw),
                flagged_papers=sum(r["flagged"] for r in results),
                papers=results,
            ),
            sort_keys=True,
            allow_nan=False,
        )
    )


if __name__ == "__main__":
    main()
