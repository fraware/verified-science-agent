# Research status and decisions

**Assessment dated January 2, 2027.** Scientific baseline
[ef0eb38a](https://github.com/fraware/verified-science-agent/commit/ef0eb38ada6db78fbf04bc77ebe7a524168cfe76).
The package is a release candidate. This is a research assessment, separate from a release decision.

[Revision index](../research/history/revisions.md) · [Reproduction and change tracking](../research/history/README.md) · [Candidate review](candidate.md)

## North Star

Build a trusted open-source instrument for independent investigation of
scientific claims, including claims produced by AI systems. The decisive
test is whether a researcher outside the development team uses VSA on an
unfamiliar paper, discovers a previously undocumented inconsistency and
produces a mathematically checkable certificate that another researcher
reproduces from the original evidence.

A useful result identifies the source, the assumptions that matter and the
smallest change that would resolve the discrepancy. When the evidence does
not determine the answer, preserve that uncertainty.

The [frozen study](../research/discovery/protocol.md) has a narrower primary
outcome. Among the first 30 eligible new papers under its intake rule,
at least one paper must contain a previously unreported flagged pair
independently confirmed incompatible on that same pair. Previously reported
and indeterminate cases contribute zero. Report false alarms, missed cases,
exclusions and disagreements even if the primary outcome is met. There is
no prospective denominator yet. Recording zero out of 30 would be misleading.
A joint-only discovery belongs in a separate study.

## Assessment

**Strongest evidence.** The system has a concrete retrospective example
where all six pairs fit, while KL and both timings fail together under a
single shared mixture and the stated rounding intervals. The
[run 4 analysis](../formal/Pairwise.md) identifies the affected values,
witnesses and sensitivity. It does not determine the authors' aggregation
procedure. The [archive](../research/uncertainty/README.md) and
[offline investigation](../research/uncertainty/table1/replay.html) let a
reviewer test inputs and alternatives. A correct proof still depends on
correct transcription, units, row mapping and the chosen aggregation model.

**Largest gap.** On the same 79 development papers, contextual triage
recovered 91 of 221 first links (41.18%), versus 65 for the default.
Precision of 91/96 concerns the aligned returns only. Of 221 links, 130 were
not recovered first. These [development results](../research/independent/reading.md)
give neither fresh-document accuracy nor measured reviewer time savings.
The [independent collection](../research/independent/custody.md) and
[prospective discovery](../research/discovery/protocol.md) have distinct
outcomes. Neither has a completed external result in this record.

**What the theory contributes.** Once a group of labelled constraints
and a downward-closed feasibility oracle are fixed, minimum conflict
search asks how many oracle calls are needed to isolate a smallest
incompatible group or certify feasibility. A call may involve a substantial
optimization. The depth theorem says nothing about total wall time, the
cost of extracting constraints or the accuracy of their interpretation.
The [solver comparison](../research/uncertainty/regions.md) and the
[proofs](../formal/README.md) answer different questions.

**Recommended allocation.** Prioritize independent custody and evidence
quality for the scientific claim. Continue mathematical work on a parallel
track, with the first engineering milestone being a replay from a real
table to its minimum conflict. Log the selected statements, rejected
mappings, calls, elapsed time and witnesses. Compare the same instances
against exhaustive subset enumeration and a deletion-based inclusion-minimal
search. Measure minimum cardinality separately from inclusion minimality.
This is a proposed evaluation, outside the frozen study.

## Work register

| Priority | Evidence at the baseline | What would close the next gap |
|---|---|---|
| P0.1–P0.2 | [Joint compatibility](../formal/Pairwise.md), [timing region](../formal/Projection.md) and [executable representation](../formal/Regions.md) | External reconstruction from original inputs, preserving conflicting interpretations |
| P0.2.24 | [Direct search](../formal/Sharp.md) and [finite rank-one cases](../formal/Prefix.lean) cover n≥2, r≥1 in Lean | Compare runtime implementations to verified semantics |
| P0.2.25–27 | [Low-rank formulas](../formal/Sharp.md) under sufficient conditions, weighted lemmas and rational checks | Formalize permutation counting, rounding, sampled rank one and asymptotic extension |
| P0.2.28–29 | [Uniqueness](../formal/Unique.lean) and [one affine row per label on the line](../formal/Half.lean) are proved | Higher-dimensional symbolic classification remains open |
| P0.2.34–44 | [Odd caps](../formal/OddCaps.md), [intermediate bounds](../formal/Seven.md) and [lottery interpreter](../formal/Deck.md) | General equality classification and automated certificate discovery remain partial |
| P0.2.45–50 | [Seven-label calculations](../formal/Seven.md), [three-layer obstruction](../formal/Band.md) and [minimum uniform ticket counts](../formal/Deck.md) | Distinguish finite replay from fully checked trees. Uniform ticket minimality does not settle support with arbitrary weights |
| P0.2.51 | [Rational and linear matching](../formal/OddFrontier.md) from U+3 through W+1, with separate rank assumptions | Formalize the matching construction, including pivot averaging, replacements and ties |
| P0.2.52, 55 | [Universal expected breakpoint](../formal/Universal.lean), [search invariant and nine/eleven specializations](../formal/Stair.lean) | Proved for d≥2, r≥d+1 on the canonical ground set. Preserve the distinction from executable Python |
| P0.2.53 | [Nine-label values](../research/uncertainty/frontier.py) for k=4–12 at r≥8 and k=13–38 at r≥7 | Extend to remaining ranks and independently check the rank-based reference recurrence |
| P0.2.54 | [Five kernel-checked lotteries](../formal/Sizes.lean) at (n,k)=(5,4),(5,5),(5,6),(7,24),(7,27) | Add the remaining fixed-budget witnesses and matching converses to the kernel |
| P0.2.56 | High-success endpoint established. Separate recursive fixed-depth prices for nine labels | Determine the expected-cost curve below the endpoint. Fixed depth does not establish that curve |
| P0.2.57 | [Finite mixture semantics](../formal/Frontier.lean) and [Lean execution](../formal/Runner.lean) | Prove code correspondence for the Python samplers and specify the entropy source |
| P0.3 | [Evidence alignment](../research/independent/reading.md) evaluated on development data | Independently assess retrieval, abstention and workload at a fixed review budget |
| P0.4 | [Reconstruction brief](reconstruction.md) and [blind material](../research/history/README.md) available | Seal an external reconstruction, reconcile discrepancies and obtain a separate specialist priority assessment |
| P0.5 | [Internal freeze](../research/discovery/freeze.json), no external intake documented | Independent timestamp, appointed reviewers and complete ordered intake under the existing protocol |
| P1.1 | [192-prompt cross-family panel](../research/independent/panel.md) prepared | Check source permissions and secure authorized provider access before running it |
| P1.2 | [Candidate procedure](candidate.md) and [issue 7](https://github.com/fraware/verified-science-agent/issues/7) | Collect two independent decisions on one exact candidate revision before tagging |

## Interpreting the leading theorem

For n=2d+1 and d≥2, write W=C(n,d), V=C(n,d−1), U=C(n,d−2).
For r≥d+1 and 0≤p≤1, the minimum worst-input expected count equals
(W+3/2)p−1/2 exactly on the high-success interval starting at
1/(2W−2V−1). Below that point the line is unattainable.
[Odd.lower](../formal/Odd.lean) supplies the lower bound,
[Breakpoint.necessary](../formal/Break.lean) constrains equality,
[Stair.universal](../formal/Universal.lean) establishes the endpoint
criterion, and [Frontier.expected](../formal/Frontier.lean) connects
executed results to the mathematical definition. No priority claim
follows from the kernel check.

## Evidence needed for the first independently reproduced discovery

| Stage | Record | Current status |
|---|---|---|
| Independent use | Researcher, prior exposure, date, exact revision and unfamiliar source selected under documented rules | No qualifying case recorded |
| Discovery | Original claim and location, source digests, inclusion log, prior-report search and alternative mappings | Retrospective examples only |
| Certificate | Exact inputs, assumptions, minimal conflict, executable check and machine-readable witness | Methods available on archived examples |
| Reproduction | Second researcher's sealed reconstruction, disagreements, reconciliation and disclosure permissions | Pending |
| Usefulness | Review time, false positives and unresolved cases against the same manual workload | Unmeasured |

Track this record separately from the study outcome. A developer-operated
study with independent adjudication would still leave independent use
unproven. Retain protected answers under independent custody.

## Next decision

A further theorem advances the search program. The decisive evidence for
the agent is a new finding confirmed under independent collection and
review. Preserve separate records for scientific replication, mathematical
priority, prospective discovery and release approval. A successful CI run
does not supply any of these judgments.
