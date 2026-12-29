# Prospective discovery study, version 1

Status: internal freeze only. No papers sampled. Before recruitment, a custodian independent of development must publicly timestamp the merged commit and freeze.json digest, name two reviewers and a tie-breaker, and record conflicts. Keep screening and review records under independent control. Use a clean checkout and Python 3.12. Record interpreter patch version and platform.

## Sampling and scope

Take the first 30 eligible new cs.LG arXiv v1 submissions strictly after the timestamp, in submission UTC then identifier order. Keep the complete ordered intake ledger including exclusions, PDF hashes, prior versions, repository links and screening reasons. Exclude prior public versions, known development examples, duplicate works and developer-authored work. If fewer than 30 qualify in 90 days or there are fewer than three independent author groups, report an incomplete study. Do not replace cases. Group connected papers by shared authorship transitively.

Eligibility needs a table reporting at least two comparable rows of positive aggregate scores on a common set of 1–32 tasks, with public exact per-task inputs, common units and a stated shared nonnegative weighted arithmetic mean. Include every such panel of 2–64 rows. Require decimal strings within the validator limits (20 digits either side), nearest rounding and known precision. Rounded component scores alone, incomparable rows and unclear aggregation are ineligible. Decide eligibility before calculating feasibility. Independently double-enter values and reconcile differences against the sources before freezing the input. Preserve precision, including trailing zeros. Record table, page, cell and source file provenance separately.

## Input and execution

One JSON array of 30 objects. Each has id, group, pdf_sha256 (lowercase hex), and tables keyed by unique panel identifier. A table looks like this synthetic example.

```json
{"page":1,"printed":{"A":"2.00","B":"3.00"},"runs":{"A":{"x":"1","y":"3"},"B":{"x":"2","y":"4"}}}
```

Custodian timestamps input digest and exclusions before running
`python -I research/discovery/audit.py --cohort cohort.json > screen.json`.
Verify the checkout against the deposited commit and `python -I research/discovery/audit.py --check` first. Archive stdout, stderr and hashes. Stop on invalid input. Document corrections as a new version and retain failed attempts. No tuning. A clean replay must match byte for byte.

## Endpoint

Automatically test every unordered row pair for shared-weight feasibility in closed rounding intervals. The unit is a paper, counted once if any pair fails. Pairwise feasibility leaves joint feasibility open. This tests autonomous detection on structured inputs. PDF selection, transcription, eligibility, independence and novelty need human checks.

Two independent assessors blinded to flags and each other reconstruct every pair from the original sources using a separate method. Lock their verdicts before revealing outputs. Classify compatible, incompatible or indeterminate. A third reviewer resolves disagreements with written reasons. Preserve unresolved cases. Check prior errata, public issues and previous reports through the intake timestamp before calling an observation new. Invite author clarification only with authorization.

Primary outcome is the count out of 30 with at least one previously unreported flagged pair independently confirmed incompatible on that same pair. Success means at least one. Indeterminate and previously reported findings contribute zero. Publish all exclusions, raw agreement, disagreements, unresolved cases, false alarms, missed cases, and counts by group including null outcomes. No population prevalence inference. Run synthetic compatible and incompatible controls from the test suite before opening the cohort. Independent replication and permission for redistribution precede any named public claim.
