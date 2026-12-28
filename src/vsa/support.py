"""Replay explicit numeric predicates. Source transcription is a separate review step."""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from decimal import Decimal
from importlib.resources import files
from pathlib import Path
from typing import Any
from urllib.parse import urlsplit

VERSION = "vsa.numeric.v1"
MAX_BYTES = 2_000_000
NUMBER = re.compile(r"-?(?:0|[1-9][0-9]{0,39})(?:\.[0-9]{1,40})?")
OPS = ("lower", "higher", "minimum", "maximum")
Record = dict[str, Any]


def _unique(items: list[tuple[str, Any]]) -> Record:
    result: Record = {}
    for key, value in items:
        if key in result:
            raise ValueError(f"duplicate JSON key {key!r}")
        result[key] = value
    return result


def _text(x: Any) -> bool:
    return isinstance(x, str) and 0 < len(x) <= 1000 and x == x.strip() and x.isprintable()


def _rows(rows: Any, keys: set[str]) -> dict[str, Record]:
    if not isinstance(rows, list) or len(rows) > 2000:
        raise ValueError("expected at most 2000 records")
    index = {}
    for row in rows:
        if not isinstance(row, dict) or set(row) != keys:
            raise ValueError(f"expected exactly {sorted(keys)}")
        if not all(_text(row[k]) for k in keys - {"values", "reference"}):
            raise ValueError("expected nonempty, printable text")
        if row["id"] in index:
            raise ValueError("duplicate record id")
        index[row["id"]] = row
    return index


def evaluate(doc: Record) -> Record:
    """Compare exact decimals only after binding scope, units, metric and operands."""
    if not isinstance(doc, dict) or set(doc) != {"schema", "claims", "evidence"}:
        raise ValueError("expected schema, claims and evidence")
    if doc["schema"] != VERSION:
        raise ValueError("unknown audit schema")
    binding = {"id", "scope", "unit", "metric"}
    sources = _rows(doc["evidence"], binding | {"url", "locator", "values"})
    claims = _rows(doc["claims"], binding | {"source", "operator", "candidate", "reference"})
    if not claims:
        raise ValueError("no claims")
    for e in sources.values():
        u = urlsplit(e["url"])
        if not u.hostname or u.scheme != "https" or u.username is not None:
            raise ValueError("source URL must be HTTPS without credentials")
        values = e["values"]
        if not isinstance(values, dict) or len(values) > 100:
            raise ValueError("expected up to 100 named observations")
        for name, value in values.items():
            if not _text(name) or not isinstance(value, str) or not NUMBER.fullmatch(value):
                raise ValueError("use named observations with plain decimal strings")
    results = []
    for c in claims.values():
        op, key, ref = c["operator"], c["candidate"], c["reference"]
        pair = op in ("lower", "higher")
        if (
            op not in OPS
            or (pair and (not _text(ref) or ref == key))
            or (not pair and ref is not None)
        ):
            raise ValueError("invalid operation or reference")
        e = sources.get(c["source"])
        result = {"id": c["id"], "citation_present": e is not None, "status": "insufficient"}
        if e is None:
            result["reason"] = "missing_source"
        elif any(c[k] != e[k] for k in ("scope", "unit", "metric")):
            result["reason"] = "scope_metric_or_unit_mismatch"
        elif key not in e["values"] or len(e["values"]) < 2 or (pair and ref not in e["values"]):
            result["reason"] = "missing_observation"
        else:
            values = {k: Decimal(x) for k, x in e["values"].items()}
            x = values[key]
            if pair:
                y = values[ref]
                ok = x < y if op == "lower" else x > y
                targets = [ref]
            else:
                y = (min if op == "minimum" else max)(values.values())
                ok = x == y
                targets = sorted(k for k, v in values.items() if v == y)
            result.update(status="supported" if ok else "contradicted", reason=op, targets=targets)
        results.append(result)
    raw = json.dumps(doc, ensure_ascii=True, sort_keys=True, separators=(",", ":")).encode()
    return {"input_sha256": hashlib.sha256(raw).hexdigest(), "input": doc, "results": results}


def render_html(report: Record) -> str:
    """Embed a replay as inert JSON. Never interpolate evidence into HTML markup."""
    data = json.dumps(report, ensure_ascii=True, sort_keys=True).replace("<", "\\u003c")
    return (
        files("vsa")
        .joinpath("support.html")
        .read_text(encoding="utf-8")
        .replace("__REPORT__", data)
    )


def command(args: argparse.Namespace) -> int:
    try:
        paths = [Path(p).resolve() for p in (args.input, args.out, args.html) if p]
        if len(set(paths)) != len(paths):
            raise ValueError("use separate input and output files")
        with Path(args.input).open("rb") as stream:
            raw = stream.read(MAX_BYTES + 1)
        if len(raw) > MAX_BYTES:
            raise ValueError("audit exceeds 2 MB")
        doc = json.loads(raw.decode("utf-8"), object_pairs_hook=_unique)
        if isinstance(doc, dict) and "input_sha256" in doc:
            report = evaluate(doc["input"])
            if json.dumps(report, sort_keys=True) != json.dumps(doc, sort_keys=True):
                raise ValueError("audit differs from recomputation")
        else:
            report = evaluate(doc)
        payload = json.dumps(report, sort_keys=True, indent=2) + "\n"
        if len(payload.encode("utf-8")) > MAX_BYTES:
            raise ValueError("expanded audit exceeds 2 MB; split the input before exporting")
        if args.out:
            Path(args.out).write_text(payload, encoding="utf-8")
        else:
            sys.stdout.write(payload)
        if args.html:
            Path(args.html).write_text(render_html(report), encoding="utf-8")
        return int(args.strict and any(r["status"] != "supported" for r in report["results"]))
    except (ValueError, KeyError, OSError, RecursionError) as exc:
        print(f"support: {exc}", file=sys.stderr)
        return 2
