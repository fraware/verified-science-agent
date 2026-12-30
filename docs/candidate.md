# Review 0.9.0rc1

This candidate retains ScientificReport 1.3.0. No tag is created on merge. The [release review](https://github.com/fraware/verified-science-agent/issues/7) calls for two independent decisions. Record the full commit, platform, result (ship, revise or defer), discrepancies and conflicts of interest. Review of the package and independent replication of the research are separate.

## Reproduce the candidate

Use a fresh checkout, Linux, Python 3.12 in a virtual environment, Git, Make, zip and Elan. The build downloads dependencies. The holdout and archive replay use local data. Run from the repository root with no previous dist or release-assets directories.

```sh
python -m pip install build
bash scripts/acceptance.sh
python scripts/check_acceptance_replay.py
python -m build
bash scripts/test_distribution.sh
bash scripts/release_assets.sh
bash formal/check.sh
python -I research/discovery/audit.py --check
vsa-table1
vsa baselines research/uncertainty/trace/aggregate.json --certificate
```

Check the [decision-time walkthrough](decision-time-quickstart.md), including a signed snapshot and trusted public key. Inspect the non-claims in the bundle. Compare the 0.8.1 fixture with the candidate. Only producer version and bundle hash change. When changing the package version, regenerate valid_pre_cutoff.json using source_report.json and cutoff 2024-01-01T00:00:00Z. Both distributions should produce identical task records, and both installed verifiers should match the archived script. Release checksums detect changed bytes when compared with a trusted manifest. A hash alone does not establish authorship.

## Research checks

- [Proof and assumptions](../formal/README.md). Each fixed candidate uses one shared dataset weight vector. The relaxed panel also permits randomized choice among runs per dataset, including the reference. For each task, its lowest and highest values suffice for the two extrema. A vertical slice of a convex polygon reaches its endpoints at original vertices or edge intersections with the strip boundaries. The solver enumerates all pairs, including those edges. Each returned endpoint has weights demonstrating attainment and a line bounding every point. If the reference interval misses the hull, the certificate gives the full reference range.
- For a feasible result, combine the lower and upper witnesses with the reported upper share. This construction needs convex mixing. It does not certify discrete run selection for interior values. An infeasible relaxation rules out discrete selection as well. Nearest rounding uses closed intervals to retain ties. Inputs are exact decimal strings.
- [Failure reconstruction](../research/independent/reading.md) uses previously inspected data. [Prospective protocol](../research/discovery/protocol.md) specifies independent custody and fresh intake. Do not start intake until the custodian records the commit and freeze digest. No external outcomes are included.
- [Archive investigation](../research/uncertainty/table1/) includes upstream source verification. Obtain a fresh reconstruction of inputs, aggregation assumptions and bounds before announcing the result as independently replicated.

## Release and communication decisions

Keep the review record tied to a single candidate commit. Collect one decision per independent reviewer on [issue 7](https://github.com/fraware/verified-science-agent/issues/7), including the exact revision, schema, offline replay, signature check and unresolved findings. Resolve any revise or defer decision before tagging. Check the tag and package version together. Verify the downloadable wheel, source distribution and checksum manifest after publication.

Scientific review follows the separate [reconstruction brief](reconstruction.md). Share that brief without numerical answers. Retain all disagreements and the initial independent records. For the [prospective study](../research/discovery/protocol.md), the custodian must timestamp the selected commit and freeze digest before intake. Keep simultaneous panel checks out of the frozen pairwise outcome.

For a public research announcement, identify the exact result reproduced and link the independent record with permission, the underlying paper, the proof and replay instructions. Describe aggregation assumptions and alternative explanations in the same announcement. Present PDF alignment as development data. If a review changes the mapping or disagrees with a threshold, publish the reconciliation before using the result as a headline. Keep release, prospective outcomes and retrospective replication distinct.
