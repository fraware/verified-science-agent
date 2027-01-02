# Blind reconstruction supplement — adaptive subset search

## Custody and scope

The coordinator gives only this sheet to the reconstruction team. Record prior exposure, conflicts of interest, software versions and start time. Preserve a timestamped digest of the answers and code before inspecting any candidate proof, implementation, experiment output or repository. If prior exposure precludes blinding, label the work as a nonblind audit. Keep reconstruction and historical priority assessment separate.

## Model

The ground set has n distinguishable labels. An adaptive query names any subset and gets one bit for whether it passes. Passing is downward closed. Every failure contains a failure of size at most r+1. The input is fixed before sampling. The task is to output any smallest failing subset, or a feasible verdict exactly when the whole ground set passes. Include the empty subset unless the stated geometric model forces it to pass. Ties are allowed unless otherwise indicated. Repeated probes cost one each. Preprocessing has no oracle access.

For randomized search allow distributions on deterministic finite trees. Every input must be solved with probability at least p. Separately minimize the maximum expected path length over inputs and the maximum depth over supported trees. Count early guesses in success. Include trees that sometimes give wrong feasible verdicts.

## Reconstruction tasks

1. Determine the exact deterministic cost for n ≥ 2 and r ≥ 1 under the promise that any infeasible input has a unique minimum-cardinality answer. Feasible inputs remain permitted. Explicitly identify which oracles in every lower-bound argument satisfy the promise.
2. Recover the entire expected-cost curves for (n,r) in {(2,1),(3,1),(3,2)}. Determine capped optimal success for every integer depth from zero through the first perfect strategy. Supply exact primal and dual evidence. Reconstruct labelled inputs independently. Record handling of constant splits, multiple successful outputs and differing path lengths within a tree.
3. For n = 6, r = 2 and p = 14/17 determine both optima by proof or give certified upper and lower bounds. Investigate sharp additive terms at fixed p in (0,1) and fixed r as n grows. Include a precise finite range of validity, boundary examples and any obstruction to extending it.
4. Replace the oracle with feasibility of a subset of n closed affine inequalities in real dimension d, one per label. Constant rows are permitted. Only the bit is returned. Determine deterministic cost on the line. Independently count the labelled oracle patterns and optimal depths at 2 ≤ n ≤ 4 and 1 ≤ d < n. Explain how simultaneous realizability across all replies is enforced. Distinguish an exact finite recurrence from a symbolic formula.
5. Seek a counterexample to each conclusion. Report all attempts and any alterations to hypotheses. For every computational claim include a single replay command, deterministic inputs, exact arithmetic checks wherever available and explicit use of numerical tolerances.

## Specialist assessment after sealing

For each claim search the literatures on monotone predicates, hidden edges, girth oracles, randomized decision trees, minimal infeasible subsystems and geometric feasibility queries. Record the databases, search strings and date. Give theorem numbers and assumptions of the closest results. Classify each claim as already established, direct corollary, substantive extension, unresolved overlap or unsupported. Distinguish minimum cardinality from inclusion minimality, and bounded depth from worst-input expected length. A negative search alone is insufficient to establish priority.

Return a signed or independently timestamped reconstruction record, a separate comparison memo after unblinding and a list of unresolved discrepancies. This sheet contains no proposed answers.
