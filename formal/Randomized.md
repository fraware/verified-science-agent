# Executable minimum-conflict search and its randomized cost

For the newer results on uniqueness, direct execution, exact low-rank randomization and one-row systems, see [Sharp.md](Sharp.md).

This extends [the deterministic width theorem](Width.md). The oracle returns one bit for a subset of a fixed n-label panel. Passing is downward closed. Every failing panel contains a failure of size at most r+1. A solution is any smallest failing subset, possibly empty, or a feasible verdict. A query never returns a witness. Let W = C(n,min(r,⌊n/2⌋)). Unless stated otherwise n ≥ 2 and r ≥ 1.

## Executing a deterministic tree

[Search.lean](Search.lean) supplies a verified reference compiler. After building the imported modules, this expression runs an oracle that fails on all pairs.

```lean
import Search
open VSA.Search VSA.Adaptive
#eval depth (optimal (Finset.range 3) 1)
#eval (run (fun a => decide (a.card < 2)) (optimal (Finset.range 3) 1)).map Finset.card
```

The outputs are 4 and `some 2`. Compile once for a panel and rank, then reuse the tree. `run` follows a single path and calls the Boolean oracle exactly once per visited internal node. `optimalSpec` proves legality, depth exactly W+1 and correctness for every valid Boolean oracle. Use `compile` with an explicit budget outside this theorem's range. It returns an option. The default leaf inside `optimal` is proved unreachable only under the theorem hypotheses.

The compiler enumerates candidate failures in increasing size and skips any superset of an existing failure. Each retained list entry is a Boolean function representing one possible oracle. Completeness only needs agreement on the original panel. At a search node it first looks for an output common to all remaining cases. Otherwise it tries informative queries and recursively solves both restricted games. `sound` and `complete` establish both directions, including empty input families. `outputSize` bounds leaves by the number of input worlds for a nonempty family.

### Computational limits

With M admissible worlds, q available queries and depth k, the compiler has at most 1+2q+⋯+(2q)^k recursive calls before accounting for early returns. The pool of candidate failures has B=Σ C(n,j) elements for 0≤j≤min(n,r+1). The crude bound M≤2^B is already prohibitive. A full binary output tree has at most 2M−1 nodes. Kernel verification of the compiler does not involve running it on every n.

For actual oracle work, [optimal.py](../research/uncertainty/optimal.py) implements the direct strategy from the width proof. It enforces the query budget and checks Boolean return types. The caller must guarantee the rank promise and consistent answers. The implementation uses O(nW) label storage and at most O(n²W²) elementary label operations with constant-time set membership and indexing, excluding the callback. There are at most (n+1)W generated panels in the scanned layers and O(W) stored positive answers. The separate rank-one routine uses prefix search. The direct Python implementation is tested, with no proved refinement into Lean.

## Randomized search

There are two distinct cost conventions. Every input must be solved with probability at least p. All distributions below are finite and permit arbitrary real weights. A seed fixes a deterministic tree.

| Cost convention | Verified bound |
|---|---|
| Maximum expected path length over inputs | (W+2)p−1 ≤ cost ≤ (W+1)p |
| Maximum depth over seeds | (W+2)p−1 ≤ cost ≤ min(W+1, ⌈pW⌉+H) |

Here 0≤p≤1, L=⌈log₂ n⌉ and H=n+1 if r≥⌊n/2⌋, otherwise H=(r+1)L+r+2. The integer lower bound rounds upward and is at least zero. The expected-cost interval has width 1−p. At zero error both costs equal W+1. With a fixed cap, any error smaller than 1/(W+2) leaves the deterministic optimum unchanged.

**Lower bound.** [Mix.lean](Mix.lean) charges distinct queries along a single baseline path. Put d=min(r,⌊n/2⌋). The baseline accepts exactly sets of size at most d. Its W single-flip alternatives each have a distinct unique answer. A further alternative accepts everything. Each tested d-set pays for at most one flip. All larger tests together distinguish the feasible alternative. All remaining alternatives follow the baseline path. Its one output solves at most one of them or the baseline. Summing successes over these W+2 inputs gives at most one plus the baseline cost, even for an incorrect tree. Averaging proves the bound, including the case where a seed intentionally guesses.

**Expected cost.** [Risk.lean](Risk.lean) counts repetitions. Running the optimal tree with probability p and immediately returning a feasible verdict otherwise gives the upper bound. This strategy permits false feasible verdicts. The narrow interval does not determine the exact expected optimum at every intermediate p.

**Fixed cap.** [Sample.lean](Sample.lean) partitions the queried ranks into W chains by adjacent-level matchings. Below the middle, take complements to reverse the matching. At the two equal middle layers every parent has all its immediate predecessors available. The normalized matchings agree at their roots. Choose m of the W chains uniformly without replacement. A fixed minimum failure is retained with probability m/W if it lies on a queried rank. A largest remaining candidate that passes retires its chain. A failure decreases the size cap. After a failure at most r further decreases are possible. Below the middle, if all selected candidates pass and all sets through size r really pass, the earlier pivotal search resolves feasibility or recovers an (r+1)-witness. At high ranks search all sizes and omit that step. The proof only needs correctness on seeds retaining a minimum witness or inputs with no witness in the searched layers. Counting how many samples contain a designated chain gives the probability guarantee. Take m=⌈pW⌉.

For fixed p>0 these inequalities imply cost/W → p uniformly over positive ranks as n grows. At rank one H=O(log n) and W=n. For larger ranks W≥C(n,2) once n≥4, whereas H=O(n log n). This limit is an arithmetic consequence of the finite inequalities.

### A second obstruction and exact finite decision

The number of possible outputs is K=1+Σ C(n,j), summing from j=0 through min(n,r+1). Each output occurs as the unique answer for some oracle. A depth-k tree has at most 2^k leaves. [Outputs.lean](Outputs.lean) bounds success by 2^k/K and gives success at least (k+1)/K when k+1≤K. Sample k+1 outputs uniformly, test in increasing size, and leave the final output as a guess. If the sample contains a minimum answer this works, including when several answers tie. The bounds coincide at k=0 and k=1. In particular games with the same W need not have the same randomized success.

For arbitrary k and rational p, `Risk.finiteGame` reduces the exact bounded-depth feasibility question to executable rational elimination. [Game.lean](Game.lean) solves each sublist of possible inputs deterministically. Each successful tree contributes a column. For any competing tree, the sublist it solves has a representative in the list of columns that does at least as well pointwise. [Distribution.lean](Distribution.lean) pushes any finite mixed strategy onto those representatives, sums weights and encodes the resulting inequalities. Nonnegative weights sum to one. Each input must receive mass at least p on solving columns. [Projection.lean](Projection.lean) eliminates the real weights exactly.

This determines the least depth for any rational error tolerance by finite decisions. A depth beyond the number of available distinct queries is unnecessary because recorded replies can be reused. The reference decision procedure explores up to 2^M sublists before elimination and has no practical large-instance guarantee. It decides a threshold and does not synthesize the mixing probabilities.

## Promises and test-size limits

[Promises.lean](Promises.lean) proves three further results.

1. For n≥3, knowing the panel fails still costs W+1. The adversary replaces the feasible alternative by a single hidden (d+1)-failure different from the baseline answer. This alternative agrees on every d-set. At n=2 and r=1 the promised cost is two.
2. With feasibility allowed, a cap b<min(n,r+1) makes exact search impossible. A single hidden (b+1)-failure cannot be distinguished from feasibility.
3. At b=r+1 and n≥2(r+1), the exact cost is C(n,r+1). The feasible path must test every allowed maximum-size panel. The strict live-layer inequality pays for descending after a failure.

`Game.decision` handles every finite menu cap with independent switches for promised failure and uniqueness of the **minimum-cardinality answer**. The uniqueness switch permits the feasible outcome unless the failure switch is also set. The unrestricted uniqueness case is resolved in [Unique.lean](Unique.lean).

## Affine inequalities

[Polyhedra.lean](Polyhedra.lean) gives a finite conic criterion for realizability with real affine inequalities on n coordinates. The dimension argument in that file denotes coordinates, independent of the number of labels. A panel must fail exactly when the selected rows generate a negative constant by nonnegative linear combinations. The proof eliminates one coordinate at a time and lifts the contradiction to the original rows. All queries share the same row system. An injective labelling restricts the model to at most one inequality per label. Repeated labels activate a whole group. Unused labels are unconstrained.

[Halfspace.lean](Halfspace.lean) applies Helly's theorem on the translated kernel of a nonzero normalizing functional. [Grouped.lean](Grouped.lean) transfers the exact W+1 lower bound to grouped inequalities in dimension r by replacing each equation with two opposite inequalities. The upper direction allows arbitrary finite groups per label. The transfer does not prove the same lower bound for one inequality per label.

## Reproduction and scope

Run `bash formal/check.sh` and `python -m pytest tests/test_width.py tests/test_optimal.py` from the repository root. See [the finite game audit](../research/uncertainty/mixed_game.md) for experiments and related work. The universal Lean results and the numerical evaluations have different trust boundaries.
