"""Audit claimed percentage reductions against every ordered pair of positive measurements."""

from __future__ import annotations

import argparse
import json
import re
import sys
from fractions import Fraction
from itertools import permutations
from typing import Any


def decimal(value: object) -> Fraction:
    """Accept bounded decimal strings so the precision of the printed claim is preserved."""
    if not isinstance(value, str) or not re.fullmatch(
        r"-?\d{1,20}(?:\.\d{1,20})?", value, re.ASCII
    ):
        raise ValueError("Expected decimal strings with at most 20 integer and fractional digits")
    return Fraction(value)


def audit(panel: dict[str, Any]) -> dict[str, Any]:
    """Rank potential comparators without inferring which one the authors used."""
    if not isinstance(panel, dict) or panel.get("schema") != "vsa.reductions.v1":
        raise ValueError("Expected vsa.reductions.v1")
    claims, runs = panel.get("reductions"), panel.get("runs")
    if (
        not isinstance(claims, dict)
        or not 1 <= len(claims) <= 32
        or not isinstance(runs, dict)
        or not 2 <= len(runs) <= 64
    ):
        raise ValueError("Expected 1–32 reductions and 2–64 runs")
    if any(not isinstance(k, str) or not k.strip() or len(k) > 96 for k in [*claims, *runs]):
        raise ValueError("Invalid run or metric name")
    targets = {k: decimal(v) for k, v in claims.items()}
    tolerance = {k: Fraction(1, 2 * 10 ** len(v.partition(".")[2])) for k, v in claims.items()}
    values = {}
    for run, row in runs.items():
        if not isinstance(row, dict) or row.keys() != claims.keys():
            raise ValueError("Every run must have exactly the reported metrics")
        values[run] = {k: decimal(v) for k, v in row.items()}
        if min(values[run].values()) <= 0:
            raise ValueError("All measurements must be strictly positive")
    pairs = []
    for base, new in permutations(sorted(runs), 2):
        changes = {k: 100 * (1 - values[new][k] / values[base][k]) for k in claims}
        errors = {k: abs(targets[k] - v) for k, v in changes.items()}
        worst = max(errors.values())
        pairs.append(
            (
                worst,
                dict(
                    reference=base,
                    candidate=new,
                    percent_reduction={k: float(v) for k, v in changes.items()},
                    max_error_pp=float(worst),
                    within_half_unit=all(errors[k] <= tolerance[k] for k in claims),
                    sign_reversals=[k for k in claims if changes[k] * targets[k] < 0],
                ),
            )
        )
    pairs.sort(key=lambda pair: pair[0])
    return dict(
        schema="vsa.reduction-audit.v1",
        pairs=[p for _, p in pairs],
        closest_count=sum(d == pairs[0][0] for d, _ in pairs),
        compatible_count=sum(p["within_half_unit"] for _, p in pairs),
    )


def unique(items):
    result = dict(items)
    if len(result) != len(items):
        raise ValueError("Duplicate JSON field")
    return result


def command(args: argparse.Namespace) -> int:
    try:
        with args.input.open("rb") as stream:
            raw = stream.read(1_048_577)
        if len(raw) > 1_048_576:
            raise ValueError("Input exceeds 1 MiB")
        result = audit(json.loads(raw, object_pairs_hook=unique))
        print(json.dumps(result, indent=2))
        return 0
    except (OSError, ValueError, RecursionError) as exc:
        print(f"Invalid reduction panel: {exc}", file=sys.stderr)
        return 2
