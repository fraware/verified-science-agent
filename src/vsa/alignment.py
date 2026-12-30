"""Conservative first-caption selection for the optional triage shortlist."""

from collections import defaultdict
from typing import Any


def align(doc: dict[str, Any], shortlist: dict[str, Any]) -> dict[str, Any]:
    """Keep every selected sentence. Withhold an automatic link on weak evidence."""
    regions = doc["regions"]
    by_name = defaultdict(list)
    for region in regions:
        by_name[region["name"]].append(region)
    # Use source order before triage, never the order of the review queue.
    previous = {}
    context = {}
    for claim in doc["claims"]:
        page = claim["page"]
        start, end = claim["lines"]
        key = (page, start, end, claim["text"])
        if page in previous:
            line, refs = previous[page]
            if (
                0 <= start - line <= 12
                and len(refs) == 1
                and not any(r["page"] == page and line < r["line"] <= start for r in regions)
            ):
                context[key] = (refs[0], line)
        refs = claim["references"]
        if refs:
            previous[page] = (end, refs)

    def decide(c):
        leads = c["leads"]
        if not leads:
            return dict(c, alignment="no_lead")
        first = leads[0]
        if first["explicit_reference"] or first["previous_reference"]:
            return dict(c, alignment="reference")
        key = (c["page"], *c["lines"], c["text"])
        if key in context:
            ref, line = context[key]
            if len(by_name[ref]) == 1:
                target = by_name[ref][0]["id"]
                lead = next((lead for lead in leads if lead["region"] == target), None)
                if lead is not None:
                    return dict(
                        c,
                        alignment="context",
                        context_line=line,
                        leads=[lead] + [x for x in leads if x["region"] != target],
                    )
        if first["shared_numbers"] and first["shared_terms"]:
            return dict(c, alignment="number_and_term")
        return dict(c, alignment="abstained", leads=[], unranked_leads=leads)

    return {
        **shortlist,
        "alignment_policy": "vsa.context.v1",
        "claims": [decide(c) for c in shortlist["claims"]],
    }
