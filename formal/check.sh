#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
python inputs.py
python row.py
python compiler_fixture.py
files=(Table1.lean Compatibility.lean Median.lean Row.lean Projection.lean Regions.lean Minimum.lean Divergence.lean Adaptive.lean Width.lean Low.lean Pairs.lean Exact.lean Affine.lean Faces.lean Subdivision.lean
       Search.lean Game.lean Mix.lean Promises.lean Polyhedra.lean Distribution.lean Risk.lean Sample.lean Outputs.lean Halfspace.lean Grouped.lean Unique.lean Direct.lean Binary.lean Thin.lean Balance.lean Cert.lean Half.lean Prefix.lean Middle.lean Cap.lean Odd.lean Shadow.lean Coupled.lean Three.lean Parity.lean Third.lean Boundary.lean Trim.lean Layered.lean Tight.lean FirstCaps.lean Tickets.lean Cross.lean Many.lean Retain.lean Quartet.lean ChainCap.lean RootSplit.lean FaceSupport.lean Orbit.lean Scan.lean Pruned.lean SevenSeed.lean Break.lean Endpoint.lean Band.lean Cover.lean FiveSeed.lean UniformDeck.lean K4.lean K5.lean K6.lean MinimumDeck.lean Runner.lean K24.lean K27.lean Sizes.lean Frontier.lean Stair.lean Universal.lean)
# Fetch only transitive imports of the checked proofs.
MATHLIB_NO_CACHE_ON_UPDATE=1 lake update
mapfile -t imports < <(awk '/^import Mathlib/ {print $2}' "${files[@]}" | sort -u)
lake exe cache get "${imports[@]}"
mkdir -p .lake/build/lib/lean
: > axioms.log
failed=0
for f in "${files[@]}"; do
  args=()
  if [[ $f =~ ^(Minimum|Adaptive|Width|Low|Pairs|Exact|Affine|Compatibility|Projection|Search|Mix|Game|Distribution|Halfspace|Promises|Sample|Outputs|Direct|Risk|Thin|Binary|Balance|Middle|Shadow|Odd|Coupled|Three|Outputs|Cap|Prefix|Parity|Third|Boundary|Trim|Layered|Tight|FirstCaps|Tickets|Cross|Many|Retain|Quartet|ChainCap|RootSplit|FaceSupport|Orbit|Scan|Pruned|SevenSeed|Break|Endpoint|Band|Cover|FiveSeed|UniformDeck|K4|K5|K6|MinimumDeck|Runner|K24|K27|Sizes|Frontier|Stair|Universal)\.lean$ ]]; then
    args=(-o ".lake/build/lib/lean/${f%.lean}.olean")
  fi
  lake env lean -t0 -DwarningAsError=true "${args[@]}" "$f" | tee -a axioms.log || failed=1
done
if (( failed )); then exit 1; fi
if grep -Eq 'sorryAx|ofReduceBool|implemented_by' axioms.log; then exit 1; fi
# Require explicit dependency reports for the public results.
for result in attainable exact_radius fixed_shift_iff relaxed_shift_iff panel_exclusion \
  fixed_frontier relaxed_frontier panel_radius Compatibility.hidden_iff \
  Compatibility.from_data Compatibility.panel_cutoff Compatibility.sharp \
  Compatibility.nestedConflict Compatibility.criticalSubset \
  Compatibility.deletionIndependent Compatibility.rankCriterion Compatibility.tightIff \
  Compatibility.coverMinimum Compatibility.dualFailure Projection.pruneIff Projection.orthantDominance \
  Projection.eliminate Projection.prune Projection.minimum Projection.certifiedIff \
  Projection.scan Projection.cell Row.segment Row.tripleFrontier Row.panelFrontier \
  Compiler.dropIff Compiler.correct Regions.canonical Regions.minimum Regions.packing \
  Regions.sizeBound Regions.transversals Regions.localCover Regions.robustIff Regions.combination \
  Aggregation.pooled Aggregation.squareBand Aggregation.worst Aggregation.pooledWeights \
  Oracle.baseline Oracle.flip Oracle.queryLower Oracle.different Oracle.recover \
  Minimize.testIff Minimize.reduceSpec Minimize.mark Minimize.optimal \
  Minimize.certifyIff Minimize.runCorrect Smallest.codes Smallest.rigid \
  Smallest.profile Smallest.flip Smallest.lower Smallest.sizes \
  Smallest.maximal Smallest.covered Smallest.threshold Smallest.upper \
  Smallest.exactLower Smallest.account Smallest.dualSize Smallest.adaptive Smallest.traceCover \
  Bounds.bracket Bounds.tangent Bounds.pooled Bounds.term \
  Bounds.enforce Bounds.positiveSpan Bounds.bisect Bounds.interval \
  Bounds.relativeCost \
  Adaptive.shrink Adaptive.layers Adaptive.upper Adaptive.binomial \
  Adaptive.sharp Adaptive.eventual Width.high Width.low Pairs.rankOne \
  Width.minimax Width.hardExact Width.threshold Affine.criterion Affine.affineExact Affine.family Affine.obstruction \
  Search.optimalSpec Search.succeeds Search.outputSize Game.decision Game.dominates \
  Mix.expected Mix.bounded Promises.tightCap Promises.impossible Promises.failed \
  Polyhedra.classification Distribution.complete Risk.finiteGame Risk.zeroError \
  Risk.upper Risk.lower Sample.sampleBound Sample.uniformBudget Outcomes.counting Outcomes.guess \
  UniqueSearch.exactCost Direct.directSpec Direct.largePairs Line.lower Line.exact \
  Cert.upper Cert.lower Thin.anchors Thin.insured Thin.guess Thin.protect Thin.lastGuess \
  Thin.balance Thin.expectedSharp Prefix.searchSpec Thin.surplus Thin.spare Middle.compensate Middle.holes Middle.reciprocalExpected Middle.twoSpare Middle.insureAll Middle.sharpExpected Middle.boundaryCap \
  Odd.proper Odd.pair Odd.lower Odd.couple Odd.upper Odd.three Odd.exactThree Odd.exactExpected Odd.threeCurve Odd.fixedBound \
  Odd.sharpCap Odd.doubleSkip Odd.third Odd.oddBoundary Tickets.reducedSpec Layered.price Layered.characterize Layered.mixed Layered.equality Odd.saturation Odd.capSaturation Outcomes.firstCaps Tickets.runSpec Outcomes.zeroPhase Tickets.legalDraw \
  Grouped.helly Odd.crossSum Odd.sharpShadow Odd.deeper Odd.pairedHoles Odd.belowThird Odd.nearCap Outcomes.quartetCap Outcomes.leafRigidity Outcomes.chainCap Odd.forcedRoot Layered.supportIff Outcomes.firstRise Outcomes.uniformIncidence Outcomes.tiedLayer Outcomes.orbitCap Outcomes.pairCover Outcomes.execution Outcomes.sweepHit Pruned.sound Pruned.checked Pruned.insure Pruned.Seven.upperInterval Breakpoint.extra Breakpoint.paid Breakpoint.necessary Pruned.Seven.breakpoint Band.fullBound Band.obstruction TicketCheck.correct TicketCheck.lottery TicketCheck.matching TicketCheck.noUniversalMatch Pruned.Five.breakpoint Pruned.Seven.certificate Pruned.Five.certificate Deck.operational Deck.capped Deck.K4.optimal Deck.K5.optimal Deck.K6.optimal Deck.multiple Deck.realized Deck.exactCalls Deck.uniform Deck.FiveRun.guarantee Deck.SevenRun.guarantee Deck.K24.optimal Deck.K27.optimal Deck.K4.size Deck.K5.size Deck.K6.size Deck.K24.size Deck.K27.size Deck.finiteValue Deck.K4.certificate Deck.K5.certificate Deck.K6.certificate Deck.K24.certificate Deck.K27.certificate Frontier.semantics Frontier.expected Frontier.departure Frontier.interval Frontier.nine Frontier.eleven Stair.descend Stair.exactLine Stair.nine Stair.eleven Stair.gaps Stair.counts Stair.universal Grouped.minimax \
  Faces.force Faces.lower \
  Faces.synthesize Faces.isFace Faces.leastFace Faces.gapRank \
  Faces.dimensionDrop Faces.facetEquiv Faces.minimum Faces.empty \
  Faces.localIff Faces.sumMinimum Pool.logSpec Pool.termSpec \
  Pool.splitIff Pool.correct Pool.width \
  Median.universal_iff Median.hull_iff Median.projection_iff Median.counterexample \
  Row.center_votes Row.witnesses Row.minima Row.gaps Row.pairwise_only \
  Row.fullMin Row.thresholds Row.hiddenWindow Row.oneMillisecond; do
  expected='[propext, Classical.choice, Quot.sound]'
  if [[ $result == Compatibility.coverMinimum || $result == Oracle.recover ||
        $result == Smallest.covered || $result == Smallest.maximal || $result == Smallest.account ]]; then
    expected='[propext, Quot.sound]'
  fi
  grep -Fxq "'VSA.$result' depends on axioms: $expected" axioms.log || {
    echo "Missing or unexpected axiom dependencies for $result" >&2
    exit 1
  }
done
