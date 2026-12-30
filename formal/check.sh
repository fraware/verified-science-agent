#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
python inputs.py
# Fetch only the transitive imports of this proof.
MATHLIB_NO_CACHE_ON_UPDATE=1 lake update
mapfile -t imports < <(awk '/^import / {print $2}' Table1.lean)
lake exe cache get "${imports[@]}"
lake env lean -t0 -DwarningAsError=true Table1.lean | tee axioms.log
! grep -Eq 'sorryAx|ofReduceBool|implemented_by' axioms.log || exit 1
grep -q 'VSA.attainable' axioms.log
grep -q "VSA.exact_radius" axioms.log
grep -q "VSA.fixed_shift_iff" axioms.log
grep -q "VSA.relaxed_shift_iff" axioms.log
grep -q "VSA.panel_exclusion" axioms.log
grep -q "VSA.fixed_frontier" axioms.log
grep -q "VSA.relaxed_frontier" axioms.log
grep -q "VSA.panel_radius" axioms.log
