"""Interpretable features for ranking sentences within a finite reading budget."""

import re
from typing import Any

from vsa.reading import COMPARISON, REFERENCE, RESULT

NAMES = (
    "direct",
    "previous",
    "comparative",
    "result",
    "percent",
    "decimal",
    "shared_decimal",
    "shared_terms",
    "nearby",
    "first_person",
    "narrative",
    "short",
    "table_like",
    "late",
    "middle",
    "single_reference",
    "multiple_references",
    "contrast",
    "conclusion",
)


# Fixed full-development fit. See research/independent/triage_eval.py.
WEIGHTS = (
    8037,
    13480,
    11459,
    6658,
    7267,
    -4724,
    7994,
    672,
    13601,
    -4965,
    6684,
    -8393,
    -1631,
    -15346,
    6776,
    11920,
    -4521,
    2871,
    4109,
)


def features(doc: dict[str, Any], claim: dict[str, Any]) -> tuple[int, ...]:
    """Use only the candidate, its top caption lead and document position."""
    if not claim["leads"]:
        return (0,) * len(NAMES)
    lead = claim["leads"][0]
    region = doc["regions"][lead["region"]]
    text = REFERENCE.sub("", claim["text"])
    words = len(re.findall(r"[a-zA-Z]{2,}", text))
    digits = len(re.findall(r"\d+", text))
    position = claim["page"] / doc["pages"]
    return tuple(
        map(
            int,
            (
                lead["explicit_reference"],
                lead["previous_reference"],
                bool(COMPARISON.search(text)),
                bool(RESULT.search(text)),
                "%" in text,
                bool(re.search(r"\d\.\d", text)),
                any("." in n for n in lead["shared_numbers"]),
                min(3, len(lead["shared_terms"])),
                abs(region["page"] - claim["page"]) <= 1,
                bool(re.search(r"\b(we|our)\b", text, re.I)),
                10 <= words <= 55,
                words < 7,
                digits > words,
                position > 0.8,
                0.3 <= position <= 0.7,
                len(claim["references"]) == 1,
                len(claim["references"]) > 1,
                bool(
                    re.search(
                        r"\b(than|while|whereas|compared|versus|across|among|over)\b", text, re.I
                    )
                ),
                bool(
                    re.search(
                        r"\b(that|suggests?|implies|indicates?|reveals?|demonstrates?)\b",
                        text,
                        re.I,
                    )
                ),
            ),
        )
    )


def rank(
    doc: dict[str, Any], limit: int, weights: tuple[int, ...] | list[int] = WEIGHTS
) -> dict[str, Any]:
    """Return a stable shortlist. Coefficients give ordinal scores, not probabilities."""
    if limit < 0 or len(weights) != len(NAMES):
        raise ValueError("Invalid budget or coefficient count")

    def score(c):
        return sum(a * b for a, b in zip(weights, features(doc, c), strict=True))

    scored = [(c, score(c)) for c in doc["claims"]]
    scored.sort(key=lambda pair: (bool(pair[0]["leads"]), pair[1]), reverse=True)
    return {
        **doc,
        "total_candidates": len(scored),
        "ranking": "vsa.triage.v1",
        "claims": [dict(c, review_score=s) for c, s in scored[:limit]],
    }
