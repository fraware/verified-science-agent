# Fixed depth and expected cost on the two middle layers

Let n = 2d+1, h = d+1, r ≥ h and W = C(n,d). A tree returns a smallest failing subset or a feasible verdict. A finite seed distribution is chosen independently of the input. All ties are accepted. See [the oracle model and earlier constructions](Middle.md).

The [multi-omission extension and exact small games](OddCaps.md) supersede the sufficient endpoints below.

## Positive depth

For d ≥ 1 and every positive integer cap k, [Odd.sharpCap](Third.lean) proves

    (W+1)p ≤ k.

The [reference argument](Odd.lean) has a stronger form for trees with an internal root. Drop the total-failure input from the scored family. The remaining 2W+2 inputs have incompatible correct answers. For any nonleaf, its number of successes on these inputs is at most the sum of its query counts on the two references. At depth k this is at most 2k. A leaf earns at most one, also within 2k. The leaf exception explains the restriction k > 0.

For d ≥ 2, [Odd.oddBoundary](Boundary.lean) proves the matching success W/(W+1) at k = W. Consequently the minimum cap is W when (W−1)/(W+1) < p ≤ W/(W+1), and W+1 when W/(W+1) < p ≤ 1. At the left endpoint the lower bound drops by one. No equality is asserted there.

Fix an h-set X and an (h+1)-set P. Ask X on every seed. The two continuations both have W−1 queries. Each continuation has W+1 modes, and any bijection pairs the modes into the same uniform seed space.

* On failure of X, W modes scan the d-layer with one specified omission and X as incumbent. One further mode scans with an omission and guesses the omitted panel if the scan clears. If no d-set fails only the extra mode risks losing. Otherwise at most one omission risks losing.
* On passage of X, W−1 modes ask P and omit a specified h-set other than X on failure of P. On passage of P use the credited sweep. Two further modes cover opposite cases. One scans all h-sets except X and guesses P on clearance. The other asks P, uses the sweep on passage, and otherwise scans with one omission, guessing that omission on clearance.

A smaller minimum is handled by descent in every mode. [The proper-shadow bound](Shadow.lean) pays for this on the upper scan. Each fixed input reaches only one continuation and loses on at most one seed.

## Expected cost from one third

[Odd.third](Third.lean) proves for d ≥ 1 and 1/3 ≤ p ≤ 1 that the optimum equals

    (W+3/2)p − 1/2.

For d ≥ 2 combine the cheaper branch of each tree from [the earlier construction](Coupled.lean). Fix a d-set x and an h-set Y distinct from X. The combined tree costs at most W. On failure of X omit x. On passage of X ask P, then omit Y if P fails. On passage of P the credited sweep fits. Any loss is covered by one of the two guesses. This argument uses a single combined tree and spends the saved query on both reference paths.

| Seed | Mass | Maximum queries |
| --- | ---: | ---: |
| Full search | (3p−1)/2 | W+1 |
| Combined search | (1−p)/2 | W |
| Return x | (1−p)/2 | 0 |
| Return Y | (1−p)/2 | 0 |

The masses sum to one. The full search plus at least one of the other three modes is correct. At p = 1/3 the full search has zero mass. A negative full-search weight below that threshold rules out this particular mixture. It does not establish a change of slope there. For d = 1 the [complete curve](Parity.lean) is max(0,(9p−1)/2).

## Small probabilities

Write N = 1 + Σ C(n,i) for i from 0 to min(n,r+1). The extra outcome is feasibility. [FirstCaps](FirstCaps.lean) proves that the optimum success at cap zero is 1/N and at cap one is 2/N. The expected cost is zero exactly up to 1/N. Each output is uniquely necessary on a valid input, so at most two such inputs are solved by one query. Sampling two distinct candidate outputs uniformly and testing the smaller candidate attains the upper bound. The empty set and feasibility are included.

For n = 5, r = 3, N = 32 and W = 10. For r ≥ 4 the extra five-element failure increases N to 33. At both ranks success 1/3 costs exactly 10/3 in expectation. The best cap-ten probability is 10/11. For d ≥ 2 the positive expected-cost region below 1/3 and the intermediate fixed caps are unresolved in general.

## Executable version

[Tickets.runSpec](Trim.lean) verifies the four-mode strategy for d ≥ 2 with Boolean input oracle, a positive denominator b and integer numerator a satisfying b ≤ 3a and a ≤ b. The deck has 2b tickets. Pass a uniform zero-based position to [Tickets.execute](Tickets.lean), retaining duplicates. Its index has type Fin (2*b), and Tickets.legalDraw bounds each selected run. The three equal-weight modes have b−a tickets each. The full search has 3a−b. Every mode returns a legal query log of length at most W+1. At least 2a tickets succeed and the sum of lengths plus b is at most (2W+3)a.

The omission is used only when selecting queries in the current layer. It is absent from the log passed to lower layers. The implementation uses sorted labels for X, P and x, with Y the complement of x. The guarantee concerns the Lean Boolean oracle, the ticket distribution and query counts. Uniform external entropy, wall time and memory are outside the theorem. Deck construction is linear in b and the explicit subset layers are exponential near the middle.

For example, the following Lean expression runs the combined search for n = 5, r = 3 and p = 1/3 on the oracle passing all subsets of size at most two. The function returns the ordered query log and the optional minimum witness. This example evaluates the log length.

```lean
import Tickets
#eval ((VSA.Tickets.execute (Finset.range 5) 3
  (fun t => decide (t.card ≤ 2)) 1 3 (by decide) (by decide)
  ⟨0, by decide⟩).1.length)
```

## General pricing and equality

[Layered](Layered.lean) accepts arbitrary query and answer types and finite scored and priced sets. The two populations split independently at each binary question. A certificate assigns a real value to each residual pair. Terminal reward must fit this value. The sum of the two successor values must fit the current value plus the total fees incurred at that query. Induction prices all deterministic trees, then averaging prices every finite mixture. The converse for a proposed value function assumes that each residual value is attained. This is a general Bellman certificate, with no assertion of automatic discovery or computational efficiency.

[Tight](Tight.lean) characterizes equality for a given feasible finite mixture. For the expected bound both reference costs must equal the claimed worst-case cost, every scored input including total failure must have exactly the target probability, and every positive-weight tree must saturate its path inequality. At the positive-cap bound the reduced scored family must have flat success and every supported tree must earn exactly 2k successes. These conditions are necessary and sufficient for attaining the respective bounds under the stated feasibility hypotheses. They do not remove correctness or cost obligations on other inputs.

## Reconstruction and priority

Run from the root of the checkout.

```sh
bash formal/check.sh
python research/uncertainty/odd_rebuild.py
```

The [separate bit-mask implementation](../research/uncertainty/odd_rebuild.py) optimizes deterministic success on the reduced scored family by exact recursion. It obtains 1 at depth zero and 2k at each k from 1 through W+1 for n = 3 and 5. This restricted game alone proves no matching algorithm. The primal reconstruction independently enumerates all 7,581 five-label ideals. Its minimum is 10 correct seeds out of 11 at depth 10. The aggregate query maxima for the expected strategy at a/b = 1/3, 2/5, 1/2, 2/3 and 1 are 20, 41, 21, 43 and 22 over 2b tickets respectively.

This is internal replication. External reproduction and specialist priority assessment are pending. [Lovász and Recski, Theorem 9](https://dml.cz/bitstream/handle/10338.dmlcz/701272/WSAA_10-1982-1_18.pdf) and [Huang, Luo and Li](https://arxiv.org/abs/2111.12900) precede the hidden-layer matroid adversary. [Marques-Silva and Janota](https://eccc.weizmann.ac.il/report/2014/031/) study selection of minimal sets under monotone predicates. [Ben-David and Blais](https://cs.uwaterloo.ca/~s4bendav/publication/bb-23/) treat minimax methods for randomized algorithms. No priority claim is made for minimax duality, Bellman recursion, complementary slackness or the hidden-layer family. The narrow results to compare are the parity correction, simultaneous omissions and the balanced width-cap construction.
