"""Recover candidate results in Poppler content order and rank numbered captions."""

from __future__ import annotations

import hashlib
import json
import re
import subprocess
import sys
import unicodedata
from pathlib import Path
from typing import Any

from vsa.locate import LIMIT, NUMBER

REFERENCE = re.compile(r"\b(table|tab\.?|figure|fig\.?)\s*(\d{1,4})\b", re.I)
CAPTION = re.compile(r"^(Table|Figure|Fig\.?)\s+(\d{1,4})\s*([:.])(?!\d)", re.I)
END = re.compile(r'(?<=[.!?])\s+(?=[“"(\[]?[A-Z])')
COMPARISON = re.compile(
    r"\b(?:outperform\w*|surpass\w*|improv\w*|increas\w*|decreas\w*|"
    r"reduc\w*|achiev\w*|exceed\w*|underperform\w*|gain\w*|drop\w*|"
    r"better|worse|higher|lower|more|less|fewer|larger|smaller|"
    r"superior|inferior|best|worst|highest|lowest|largest|smallest|"
    r"faster|slower|similar|comparable|significant\w*|consisten\w*)\b",
    re.I,
)
RESULT = re.compile(
    r"\b(?:show\w*|found|find|observe\w*|suggest\w*|demonstrat\w*|"
    r"indicat\w*|reveal\w*|confirm\w*|report\w*|result\w*|conclud\w*|"
    r"yield\w*|reach\w*|perform\w*|scor\w*|accurac\w*|precision|recall|"
    r"loss|error\w*|robust\w*|correlat\w*|effect\w*|associat\w*|"
    r"average|mean|variance|median|rate|proportion|respectively)\b",
    re.I,
)
WORD = re.compile(r"[a-z][a-z0-9-]{3,}")
STOP = set(
    "with that from were this these those have which than their each other results table figure shows shown performance model models using when over most also more used data".split()
)


def name(m: re.Match[str]) -> str:
    return ("Table" if m[1].lower().startswith("tab") else "Figure") + " " + m[2]


def terms(text: str) -> set[str]:
    return set(WORD.findall(text.casefold())) - STOP


def candidate(text: str) -> bool:
    """Identify result-like language, including comparisons lacking explicit numbers."""
    if len(text) > 1600:
        return False
    words = len(re.findall(r"[a-zA-Z]{2,}", text))
    if words < 4 and words >= 2 and NUMBER.search(text) and COMPARISON.search(text):
        return True
    if words < 3:
        return False
    return bool(
        REFERENCE.search(text)
        or COMPARISON.search(text)
        or RESULT.search(text)
        or re.search(r"\d\s*%", text)
    )


def sentences(lines: list[str], captions: set[int]):
    """Yield one-based raw line spans. Never cross a page or a caption boundary."""
    pending = ""
    start = 1
    for i, line in enumerate(lines, 1):
        if (
            not line
            or i in captions
            or len(line) > 1600
            or (len(NUMBER.findall(line)) >= 3 and len(re.findall("[a-zA-Z]{2,}", line)) < 4)
        ):
            if pending:
                yield start, i - 1, pending
            pending = ""
            continue
        if pending and (
            len(pending) + len(line) > 1600
            or (
                len(pending) < 80
                and not pending.endswith((".", "?", "!"))
                and re.fullmatch(r"(?:\d+(?:\.\d+)*\s+)?[A-Z][\w -]{1,60}", pending)
                and line[0].isupper()
                and len(pending.split()) < 6
            )
        ):
            yield start, i - 1, pending
            pending = ""
        if not pending:
            start = i
        joined = (pending + " " + line).strip()
        offset = 0
        for split in END.finditer(joined):
            part = joined[offset : split.start()]
            if re.search(r"(?:\b(?:Fig|Tab|Dr|Mr|Ms|vs|al)|e\.g|i\.e|\b[A-Z])\.$", part):
                continue
            yield start, i - 1 if split.start() == len(pending) else i, part
            start = i
            offset = split.end()
        pending = joined[offset:]
    if pending:
        yield start, len(lines), pending


def locate(text: str) -> dict[str, Any]:
    pages = text.rstrip("\f").split("\f")
    claims = []
    regions = []
    for page, raw in enumerate(pages, 1):
        lines = [
            " ".join(unicodedata.normalize("NFKC", s).replace("\u00ad", "").split())
            for s in raw.splitlines()
        ]
        captions = set()
        for i, line in enumerate(lines, 1):
            m = CAPTION.match(line)
            if not m:
                continue
            if (
                m[3] == "."
                and i > 1
                and lines[i - 2]
                and lines[i - 2][-1] not in ".!?"
                and lines[i - 2][-1].islower()
            ):
                continue
            captions.add(i)
            rows = [
                (j + 1, lines[j])
                for j in range(max(0, i - 25), min(len(lines), i + 24))
                if j + 1 != i and len(lines[j]) <= 500 and NUMBER.search(lines[j])
            ]
            regions.append(
                dict(
                    id=len(regions), page=page, line=i, name=name(m), caption=line[:1600], rows=rows
                )
            )
            if len(regions) > 500:
                raise ValueError("Too many captions. Extract a smaller section.")
        previous = None
        for lo, hi, s in sentences(lines, captions):
            refs = list(dict.fromkeys(name(m) for m in REFERENCE.finditer(s)))
            if candidate(s):
                claims.append(
                    dict(
                        page=page,
                        lines=[lo, hi],
                        text=s,
                        references=refs,
                        preceding=previous[1]
                        if previous and lo - previous[0] <= 1 and previous[0] not in captions
                        else [],
                    )
                )
                if len(claims) > 5000:
                    raise ValueError("Too many candidates. Extract a smaller section.")
            previous = hi, refs
    if len(claims) * len(regions) > 200000:
        raise ValueError("Too many candidate matches. Extract a smaller section.")
    features = []
    for r in regions:
        nums = [(i, set(NUMBER.findall(s))) for i, s in r["rows"]]
        features.append((terms(r["caption"]), nums))
    for c in claims:
        ranks = []
        tokens = terms(c["text"])
        numbers = set(NUMBER.findall(REFERENCE.sub("", c["text"])))
        for r, (words, rows) in zip(regions, features, strict=True):
            direct = r["name"] in c["references"]
            nearby = r["name"] in c["preceding"]
            distance = abs(c["page"] - r["page"])
            shared = set()
            for i, values in rows:
                if distance or not c["lines"][0] <= i <= c["lines"][1]:
                    shared.update(numbers & values)
            overlap = tokens & words
            if not (direct or nearby or shared or overlap or distance <= 1):
                continue
            strength = sum(1 if "." in x or len(x) > 1 else 0.1 for x in sorted(shared))
            rank = (
                direct,
                nearby,
                2 * min(strength, 3) + min(len(overlap), 4) - min(distance, 6),
                -distance,
                -abs(c["lines"][0] - r["line"]),
                -r["id"],
            )
            ranks.append(
                (
                    rank,
                    dict(
                        region=r["id"],
                        explicit_reference=direct,
                        previous_reference=nearby,
                        shared_numbers=sorted(shared),
                        shared_terms=sorted(overlap),
                    ),
                )
            )
        c["leads"] = [lead for _, lead in sorted(ranks, reverse=True)[:3]]
    return dict(
        schema="vsa.leads.reading.v1",
        status="unreviewed",
        pages=len(pages),
        line_basis="pdftotext -raw",
        regions=regions,
        claims=claims,
    )


def extract(path: Path) -> dict[str, Any]:
    with path.open("rb") as stream:
        raw = stream.read(LIMIT + 1)
    if len(raw) > LIMIT or not raw.startswith(b"%PDF-"):
        raise ValueError("Expected a PDF up to 32 MiB")
    proc = subprocess.run(
        ["pdftotext", "-raw", "-enc", "UTF-8", "-", "-"],
        input=raw,
        capture_output=True,
        timeout=45,
        check=True,
    )
    if not proc.stdout.strip() or len(proc.stdout) > 8 * 1024 * 1024:
        raise ValueError("Missing or excessive PDF text. Use OCR or a smaller section.")
    return dict(sha256=hashlib.sha256(raw).hexdigest(), **locate(proc.stdout.decode()))


def priority(claim: dict[str, Any]) -> int:
    """Rank evidence-bearing statements for review. Scores are ordinal, never probabilities."""
    if not claim["leads"]:
        return 0
    lead = claim["leads"][0]
    text = REFERENCE.sub("", claim["text"])
    measured = bool(re.search(r"\d(?:\.\d+|\s*%)", text))
    comparative = bool(COMPARISON.search(text))
    return (
        5 * int(lead["explicit_reference"])
        + 2 * int(lead["previous_reference"])
        + 3 * int(measured)
        + 2 * int(comparative)
        + int(bool(RESULT.search(text)))
        + min(2, len(lead["shared_terms"]))
        + int(bool(lead["shared_numbers"]))
    )


def shortlist(doc: dict[str, Any], limit: int) -> dict[str, Any]:
    """Take a document-wide review budget with stable source-order tie breaking."""
    if limit < 0:
        raise ValueError("Negative review budget")
    ranked = sorted(doc["claims"], key=priority, reverse=True)
    return {
        **doc,
        "total_candidates": len(ranked),
        "claims": [dict(c, review_score=priority(c)) for c in ranked[:limit]],
    }


def command(args) -> int:
    triage = getattr(args, "triage", False)
    contextual = getattr(args, "contextual", False)
    if contextual and not triage:
        print("--contextual needs --triage", file=sys.stderr)
        return 2
    if triage and (not args.reading_order or args.max_claims is None):
        print("--triage needs --reading-order and --max-claims", file=sys.stderr)
        return 2
    if not args.reading_order:
        if args.max_claims is not None:
            print("--max-claims needs --reading-order", file=sys.stderr)
            return 2
        from vsa.locate import command as legacy

        return legacy(args)
    try:
        if args.max_claims is not None and args.max_claims < 1:
            raise ValueError("Expected a positive --max-claims")
        report = extract(args.input)
        if args.max_claims is not None:
            if triage:
                from vsa.triage import rank

                selected = rank(report, args.max_claims)
                if contextual:
                    from vsa.alignment import align

                    selected = align(report, selected)
                report = selected
            else:
                report = shortlist(report, args.max_claims)
        with args.out.open("x", encoding="utf-8") as stream:
            json.dump(report, stream, ensure_ascii=False, indent=2)
        print(
            f"{len(report['claims'])} candidates, {len(report['regions'])} regions. Manual review pending."
        )
        return 0
    except (OSError, ValueError, subprocess.SubprocessError) as exc:
        print(f"Reading-order extraction failed: {exc}", file=sys.stderr)
        return 2
