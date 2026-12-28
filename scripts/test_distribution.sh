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
for file in scripts/{scitab_full,swap_sensitivity,paper_scan,check_runs}.py docs/full-study.md; do
    # Compare against the checkout rather than trusting a successful build.
    cmp "$root/$file" "${src[0]}$file"
done
diff -r "$root/examples/study" "${src[0]}examples/study"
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
