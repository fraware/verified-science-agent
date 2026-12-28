"""Find candidate empirical statements and nearby numeric evidence in text PDFs."""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path
from typing import Any

NUMBER = re.compile(r"(?<!\w)\d+(?:,\d{3})*(?:\.\d+)?")
SIGNAL = re.compile(
    r"\b(?:achiev\w*|compar\w*|improv\w*|increas\w*|decreas\w*|reduc\w*|reach\w*|outperform\w*|fail\w*|slower|faster|lowest|highest|best|accuracy|loss|divergence|scores?)\b",
    re.I,
)
CAPTION = re.compile(r"\b(Table|Figure)\s+(\d+)[.:]", re.I)
LIMIT = 32 * 1024 * 1024


def locate(text: str) -> dict[str, Any]:
    """Return one-based page and layout line numbers. Scores rank leads only."""
    pages = [page.splitlines() for page in text.rstrip("\f").split("\f")]
    regions = []
    claims = []
    for page, lines in enumerate(pages, 1):
        block: list[tuple[int, str]] = []

        def flush(block: list[tuple[int, str]], page: int) -> None:
            if not block:
                return
            sentence = " ".join(line for _, line in block)
            for part in re.split(r"(?<=[.!?])\s+(?=[A-Z])", sentence):
                if SIGNAL.search(part) and (
                    NUMBER.search(part)
                    or re.search(r"outperform|lowest|highest|best|increased", part, re.I)
                ):
                    claims.append(dict(page=page, lines=[block[0][0], block[-1][0]], text=part))
            block.clear()

        for i, raw in enumerate(lines):
            line = " ".join(raw.split())
            match = CAPTION.search(line)
            if match and (match.start() == 0 or line[match.end() - 1] == ":"):
                flush(block, page)
                lo, hi = max(0, i - 24), min(len(lines), i + 25)
                rows = [
                    (j + 1, " ".join(lines[j].split()))
                    for j in range(lo, hi)
                    if j != i and NUMBER.search(lines[j])
                ]
                regions.append(
                    dict(
                        page=page,
                        line=i + 1,
                        name=match[1].title() + " " + match[2],
                        caption=line,
                        rows=rows,
                    )
                )
            elif not line or len(NUMBER.findall(line)) >= 3 and re.search(r"\S\s{3,}\S", raw):
                flush(block, page)
            else:
                block.append((i + 1, line))
                if line.endswith((".", "!", "?")) or len(block) >= 6:
                    flush(block, page)
        flush(block, page)
    if len(claims) > 5000 or len(regions) > 500 or len(claims) * len(regions) > 200000:
        raise ValueError("Too many candidate matches. Extract a smaller section.")
    for region_id, r in enumerate(regions):
        r["id"] = region_id

    for claim in claims:
        ranks = []
        for r in regions:
            nums = {
                num
                for j, line in r["rows"]
                if claim["page"] != r["page"] or not claim["lines"][0] <= j <= claim["lines"][1]
                for num in NUMBER.findall(line)
            }
            shared = sorted(set(NUMBER.findall(claim["text"])) & nums)
            cited = bool(re.search(r"\b" + re.escape(r["name"]) + r"\b", claim["text"], re.I))
            distance = abs(claim["page"] - r["page"])
            if cited or shared or distance <= 1:
                ranks.append((cited, len(shared), -distance, r["id"], shared))
        claim["leads"] = [
            dict(region=i, explicit_reference=c, shared_numbers=s)
            for c, _, _, i, s in sorted(ranks, reverse=True)[:3]
        ]
    return dict(
        schema="vsa.leads.v1", status="unreviewed", pages=len(pages), regions=regions, claims=claims
    )


def extract(path: Path) -> dict[str, Any]:
    """Use Poppler on a bounded input, never execute embedded document content."""
    with path.open("rb") as stream:
        raw = stream.read(LIMIT + 1)
    if len(raw) > LIMIT or not raw.startswith(b"%PDF-"):
        raise ValueError("Expected a PDF up to 32 MiB")
    proc = subprocess.run(
        ["pdftotext", "-layout", "-enc", "UTF-8", "-", "-"],
        input=raw,
        capture_output=True,
        timeout=45,
        check=True,
    )
    if not proc.stdout.strip() or len(proc.stdout) > 8 * 1024 * 1024:
        raise ValueError("Missing or excessive PDF text. Use OCR or a smaller section.")
    return dict(sha256=hashlib.sha256(raw).hexdigest(), **locate(proc.stdout.decode()))


def command(args: argparse.Namespace) -> int:
    try:
        report = extract(args.input)
        with args.out.open("x", encoding="utf-8") as stream:
            json.dump(report, stream, ensure_ascii=False, indent=2)
        print(
            f"{len(report['claims'])} candidate statements, {len(report['regions'])} regions. Manual review pending."
        )
        return 0
    except (OSError, ValueError, subprocess.SubprocessError) as exc:
        print(
            f"PDF extraction failed (needs Poppler pdftotext and a new output file): {exc}",
            file=sys.stderr,
        )
        return 2
