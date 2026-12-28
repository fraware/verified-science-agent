"""Offline custodian workflow for a prospective, independently annotated collection."""

import argparse
import json
import re
from pathlib import Path

from evaluate import metrics, normalize
from prepare import digest


def encode(obj):
    return (
        json.dumps(obj, sort_keys=True, ensure_ascii=False, allow_nan=False).encode("utf-8") + b"\n"
    )


def batch(documents, prior):
    """Opaque IDs bind input order and text. Keep provenance with the custodian."""
    sources = set(prior)
    seen = set()
    rows = []
    for doc in documents:
        source = doc["source"]
        if (
            not isinstance(source, str)
            or not source.strip()
            or source != source.strip()
            or source in sources
        ):
            raise ValueError("Repeated, excluded or missing source")
        sources.add(source)
        if not isinstance(doc["sentences"], list) or not doc["sentences"]:
            raise ValueError("Empty document")
        for text in doc["sentences"]:
            if not isinstance(text, str) or not normalize(text) or normalize(text) in seen:
                raise ValueError("Empty or repeated sentence")
            seen.add(normalize(text))
            rows.append(dict(id=f"s{len(rows) + 1:06}", text=text))
    if not rows:
        raise ValueError("Empty batch")
    return dict(items=rows)


def validate(data, manifest, *, prediction=False):
    if data["batch"] != digest(encode(manifest)):
        raise ValueError("Batch digest mismatch")
    rows = data["rows"]
    if not isinstance(rows, list) or [r["id"] for r in rows] != [
        x["id"] for x in manifest["items"]
    ]:
        raise ValueError("Missing, duplicated or reordered decisions")
    if not isinstance(data["reader"], str) or not data["reader"].strip():
        raise ValueError("Missing reader identifier")
    for row in rows:
        if type(row["claim"]) is not bool:
            raise ValueError("Expected boolean claim decision")
        links = row["links"]
        if not isinstance(links, list) or any(
            not isinstance(x, str) or not re.fullmatch(r"(Table|Figure) [1-9][0-9]*", x)
            for x in links
        ):
            raise ValueError("Expected a list of numbered captions")
        if (
            (links and not row["claim"])
            or len(set(links)) != len(links)
            or (prediction and len(links) > 3)
        ):
            raise ValueError("Invalid links")
    return [(r["claim"], frozenset(r["links"])) for r in rows]


def assess(manifest, first, second, final, predictions):
    """Publish disagreements even after adjudication. Score links by sentence and ID."""
    names = [d["reader"].casefold().strip() for d in (first, second, final, predictions)]
    if len(set(names)) != 4:
        raise ValueError("Expected distinct roles")
    a, b, gold = [validate(d, manifest) for d in (first, second, final)]
    pred = validate(predictions, manifest, prediction=True)
    for x, y, z in zip(a, b, gold, strict=True):
        if x == y and x != z:
            raise ValueError("Consensus changed during adjudication")

    def counts(values):
        return sum(c for c, _ in values), sum(len(s) for _, s in values)

    pc, pl = counts(pred)
    gc, gl = counts(gold)
    return dict(
        batch=first["batch"],
        sentences=len(a),
        claim_disagreements=sum(x[0] != y[0] for x, y in zip(a, b, strict=True)),
        link_disagreements=sum(x[1] != y[1] for x, y in zip(a, b, strict=True)),
        claims=metrics(sum(x[0] and y[0] for x, y in zip(pred, gold, strict=True)), pc, gc),
        links=metrics(sum(len(x[1] & y[1]) for x, y in zip(pred, gold, strict=True)), pl, gl),
    )


def read(path):
    return json.loads(path.read_bytes())


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="action", required=True)
    make = commands.add_parser("prepare")
    make.add_argument("documents", type=Path)
    make.add_argument("excluded", type=Path)
    make.add_argument("directory", type=Path)
    run = commands.add_parser("score")
    for name in ("manifest", "first", "second", "final", "predictions"):
        run.add_argument(name, type=Path)
    args = parser.parse_args()
    if args.action == "prepare":
        manifest = batch(
            read(args.documents), args.excluded.read_text(encoding="utf-8").splitlines()
        )
        blank = dict(
            reader="",
            batch=digest(encode(manifest)),
            rows=[dict(id=x["id"], claim=None, links=[]) for x in manifest["items"]],
        )
        args.directory.mkdir(mode=0o700, parents=True, exist_ok=False)
        (args.directory / "manifest.json").write_bytes(encode(manifest))
        (args.directory / "blank.json").write_bytes(encode(blank))
        print(blank["batch"])
    else:
        print(
            json.dumps(
                assess(
                    *(
                        read(p)
                        for p in (
                            args.manifest,
                            args.first,
                            args.second,
                            args.final,
                            args.predictions,
                        )
                    )
                ),
                indent=2,
            )
        )
