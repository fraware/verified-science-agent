#!/usr/bin/env bash
# Verify what a user receives, outside both the source checkout and the build environment.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cd "$work"
unset PYTHONPATH
python -m venv env
source env/bin/activate
python -m pip install "$root"/dist/*.whl
python -m pip check
tar -xzf "$root"/dist/*.tar.gz
src=(verified_science_agent-*/)
# Detect omissions even when a missing file is not exercised by the CLI.
if git -C "$root" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git -C "$root" ls-files -z -- benchmarks docs examples formal integrations research schemas scripts src tests ui web >tracked
    while IFS= read -r -d '' file; do
        cmp "$root/$file" "${src[0]}$file"
    done <tracked
fi
(cd "${src[0]}" && python formal/inputs.py && python -I research/discovery/audit.py --check)
vsa benchmark --out benchmark.json
vsa support "${src[0]}examples/study/papers.json" --out audit.json --html review.html
vsa support audit.json --out replay.json
cmp audit.json replay.json
python - <<'PY'
import json
from pathlib import Path
summary = json.loads(Path("benchmark.json").read_text())
assert summary["passed"] == summary["total"] >= 66
assert not summary["partial_review_tasks"]
assert len(json.loads(Path("audit.json").read_text())["results"]) == 15
assert "__REPORT__" not in Path("review.html").read_text()
PY

# Compare source data byte for byte, and run from each installed artifact.
for path in research/uncertainty/table1/{replay.html,verify.py} ui/{app.py,decision_panel.py} examples/decision_time/source_report.json scripts/check_acceptance_replay.py formal/{Table1.lean,check.sh} research/discovery/{protocol.md,audit.py,freeze.json} scripts/release_assets.sh; do
    cmp "$root/$path" "${src[0]}$path"
done
python "${src[0]}research/uncertainty/table1/shift.py" | cmp - "${src[0]}research/uncertainty/table1/shift.json"
python "${src[0]}research/uncertainty/table1/panel.py" | cmp - "${src[0]}research/uncertainty/table1/panel.json"
vsa-table1 >wheel-certificate.json
python "${src[0]}research/uncertainty/table1/verify.py" >source-certificate.json
cmp wheel-certificate.json source-certificate.json
vsa baselines "${src[0]}research/uncertainty/trace/aggregate.json" >aggregate.json
cmp aggregate.json "${src[0]}research/uncertainty/trace/bounds.json"
python -m venv source-env
source-env/bin/python -m pip install "$root"/dist/*.tar.gz
source-env/bin/python -m pip check
source-env/bin/vsa-table1 >installed-source.json
cmp installed-source.json wheel-certificate.json
source-env/bin/vsa benchmark --out from-source.json
python - <<'PY'
import json
from pathlib import Path
assert json.loads(Path("benchmark.json").read_bytes())["results"] == json.loads(Path("from-source.json").read_bytes())["results"]
PY
