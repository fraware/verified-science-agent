#!/usr/bin/env bash
# Run in a clean checkout after the acceptance replay and package build.
set -euo pipefail
vsa verify-bundle reports/bundle
vsa attest reports/brca1_report.json --out reports/attestation.json --subject-name report.json
vsa verify-attestation reports/brca1_report.json reports/attestation.json --subject-name report.json
vsa support examples/study/papers.json --out reports/comparisons.json --html reports/review.html
(cd reports/bundle && zip -r ../vsa-bundle.zip .)
mkdir release-assets
vsa baselines research/uncertainty/trace/aggregate.json --certificate > release-assets/certificate.json
cp dist/*.whl dist/*.tar.gz reports/{comparisons.json,review.html,brca1_report.json,brca1_report.md,audit.json,attestation.json,benchmark_summary.json,benchmark_repeat.json,acceptance_baseline.json,replay_manifest.json,vsa-bundle.zip} examples/study/{scores.json,predictions.csv} schemas/scientific_report.schema.json research/uncertainty/table1/{replay.html,verify.py,shift.py,shift.json,panel.py,panel.json} release-assets/
(cd release-assets && sha256sum * > SHA256SUMS && sha256sum --check SHA256SUMS)
