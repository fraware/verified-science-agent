"""Keep explicitly restricted evidence available for provenance review only."""

from __future__ import annotations

from typing import Any

from vsa.provenance.source_record import declared_availability

Record = dict[str, Any]


def partition_evidence(
    evidence: list[Record], records: list[Record]
) -> tuple[list[Record], dict[str, list[str]]]:
    """Respect both supplied records and view flags. A cutoff date alone is not a violation."""
    sources = {r["source_id"]: r for r in records if r.get("source_id")}
    eligible = []
    restricted = {}
    for ev in evidence:
        meta = ev.get("domain_metadata") or {}
        availability = {
            declared_availability(ev),
            sources.get(ev.get("source_id"), {}).get("source_availability"),
        }
        reasons = []
        if "unavailable" in availability:
            reasons.append("UNAVAILABLE_SOURCE")
        if "substituted" in availability:
            reasons.append("SOURCE_SUBSTITUTION")
        if any(
            meta.get(k) is True
            for k in ("post_cutoff", "beyond_temporal_cutoff", "temporal_cutoff_violation")
        ):
            reasons.append("TEMPORAL_CUTOFF")
        if reasons:
            restricted[ev["evidence_id"]] = reasons
        else:
            eligible.append(ev)
    return eligible, restricted


def restriction_claims(restricted: dict[str, list[str]], existing: list[Record]) -> list[Record]:
    """Describe metadata and review needs separately, with no scientific conclusion."""
    result = []
    taken = {c["claim_id"] for c in existing}
    for eid, reasons in restricted.items():
        for kind, boundary, text in [
            (
                "observation",
                "safe_summary",
                f"Source metadata for {eid} records {', '.join(reasons)}.",
            ),
            (
                "summary",
                "requires_domain_review",
                f"Review the eligibility of {eid} before drawing a scientific conclusion.",
            ),
        ]:
            cid = f"review-{eid}-{kind}"
            while cid in taken:
                cid += "-1"
            taken.add(cid)
            result.append(
                dict(
                    claim_id=cid,
                    claim_type=kind,
                    claim_text=text,
                    evidence_ids=[eid],
                    source_spans=[],
                    inference_method="rule",
                    confidence=1.0,
                    review_boundary=boundary,
                    uncertainty_level="low",
                    support_level="high",
                )
            )
    return result
