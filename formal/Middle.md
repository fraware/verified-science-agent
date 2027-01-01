# Two middle layers and five affine reports

See [Sharp](Sharp.md) for the subset oracle and earlier bounds. Let n be the number of labels, r the rank bound, d = min(r,⌊n/2⌋) and W = C(n,d). We count queries with multiplicity. A finite random seed selects a deterministic tree before seeing the fixed input. Every input needs success at least p, with any one minimum accepted. Feasibility and the empty failure are included.

## Kernel-checked results

[Prefix.searchSpec](Prefix.lean) certifies the executable Lean dispatcher for n ≥ 2 and r ≥ 1. Its log contains only legal queries and has length at most W+1. The input is a Boolean oracle satisfying Valid. The previously existential finite plans are now data interpreted by prefix and partner searches. Executable guards exercise all sixteen intermediate sizes. The proof concerns the Lean function. It gives no runtime bound for enumeration or translation guarantee for Python.

For n ≥ 4, r ≥ 2, and either 2r ≤ n or n even, the following statements hold.

* [Middle.sharpExpected](Middle.lean) gives exact minimum worst-input expected cost (W+2)p−1 for 1/2 ≤ p ≤ 1.
* [Middle.boundaryCap](Cap.lean) gives exact maximum success (W+1)/(W+2) when every tree has depth at most W. Thus the minimum cap is W for W/(W+2) < p ≤ (W+1)/(W+2) and W+1 above that interval, by the path inequality and deterministic upper bound.

The key is a first query P of size d+1 whose passing branch needs at most W−1 more queries. In the low regime choose a disjoint d-set as the center of the star search. Every d-set under a star probe lies outside the shadow of P. In the even middle regime, strengthen the chain sweep by saving the last unit when descending from the middle layer.

For a prescribed d-set x, omit x on the failing branch and return P if all other d-sets pass. Whenever there is a live (d−1)-set, the live d-layer has at least two more members than the lower layer. This follows from the stronger surplus estimate below. This pays for both the omission and descent on the first failure. The resulting tree Aₓ loses only if x is the unique minimum.

For expectation mix the exact tree with weight 2p−1, a uniform Aₓ with weight 1−p, and an immediate uniform d-guess with weight 1−p. Every possible loss is compensated by the matching guess. For the cap use W+2 equiprobable seeds. Use each Aₓ once. One extra tree searches the d-layer and guesses P if it clears. The other queries P first, solves the passing branch, and on failure searches the d-layer with one omitted set as final guess. On an input with a failure through d both extra trees succeed. Otherwise all Aₓ succeed and at least one extra tree succeeds according to the answer on P. This includes ties.

## Expected cost below one half

For **2 ≤ r and 2r ≤ n**, write W = C(n,r). [Middle.reciprocalExpected](Middle.lean) proves

    Expected(s,r,p,c) ↔ (W+2)p−1 ≤ c     for 1/(n−r) ≤ p ≤ 1.

This includes n = 2r. At any fixed positive p ≤ 1 the condition holds throughout this rank range once n ≥ 2/p. The threshold is sufficient. There is no claim of necessity or of a matching fixed cap here.

**Spare queries.** Take any nonempty family D of live (r−1)-sets and let F be the live r-sets. Reserve all n−r+1 extensions of one member a of D. Each other member b loses at most one extension since a common extension must equal the union of a and b. Every b retains at least n−r ≥ r extensions, and each extension contains at most r members of D. Counting incidences outside the reserve proves

    |F| ≥ |D| + n−r.

A single live (r−1)-set together with its upper shadow attains equality. Thus any h = n−r−1 omissions leave a strict surplus on every transcript with a live lower panel. [Thin.surplus and Thin.spare](Thin.lean) prove the bound and its application to restricted scanning.

**One fixed set of omissions.** Retain the star centered at an r-set B. Choose r−1 labels C outside B and form H by adding one label to C in h distinct ways. For r = 2 take all additions outside B and C. For r ≥ 3 any h additions outside C work. Every omission has at least two labels outside B. The star probes retain their full r-shadows. The restricted tree has depth at most W+1−h and succeeds unless some member of H is a minimum.

**Matching guesses.** Put a = (1−p)/h. Choose the exact tree with probability p−a, the restricted tree with probability a, and an immediate guess of each member of H with probability a apiece. The threshold is exactly the condition p−a ≥ 0. Whenever the restricted tree loses, at least one guess wins. The expected depth bound is

    (p−a)(W+1) + a(W+1−h) = (W+2)p−1.

[Middle.compensate](Middle.lean) combines this construction with the path lower bound. It uses no random relabeling or integer rounding. For n = 6, r = 3 and p = 1/3, the restricted tree costs at most 19 and each of the two guesses costs zero. The exact expected optimum is 19/3.

## Odd high rank

[The combined strategy](Frontier.md) extends the expected formula down to p = 1/3. The earlier coupled proof below uses p ≥ 1/2.

[Odd.exactExpected](Parity.lean) certifies the following exact expected cost for n = 2d+1, d ≥ 1, r ≥ d+1 and 1/2 ≤ p ≤ 1.

    (W+3/2)p − 1/2.

[Odd.lower](Odd.lean) also works for d = 1 and for all p. At cap k, [Odd.fixedBound](Parity.lean) implies p ≤ (2k+1)/(2W+3), since depth bounds every path length. [The positive-cap bound and matching width-cap construction](Frontier.md) sharpen this result. The cost exceeds the one-path expression by (1−p)/2, which vanishes at p = 1.

### Two reference inputs

Write G and H for passing exactly through sizes d and h = d+1 respectively. Use W worlds L obtained by removing one d-set from G, W worlds U obtained by removing one h-set from H, and add H, total feasibility F and total failure E. These 2W+3 valid inputs have disjoint answer sets. In particular H accepts any output of size h+1, while no other input does. G is priced only for cost.

For any deterministic tree the number of successes is at most the sum of its query counts on G and H plus one. First omit E. A leaf then scores at most one, and we claim a nonleaf scores at most the sum of the two counts with no additive term. Induct on the tree. At a root where G and H agree, at most one scored world differs (one L or F). Apply induction to the common child, allowing one for a leaf. The two root visits pay both units.

At a root X of size h the references separate. On the G side there are the L worlds and the single U missing X. Along the G path in this child each probe distinguishes at most one of these worlds from G. A small probe singles out at most one L, and a larger probe can only distinguish the exceptional U. On the H side there are H, F and the remaining U. Each probe distinguishes at most one of these from H. In each child the remaining common leaf earns at most one. These two units are paid by the root. Restore E for at most one further success at a nonleaf, while a leaf still earns at most one overall. Averaging proves the bound.

### Three labels

For d = 1 the proper-shadow estimate below fails. [Odd.three](Three.lean) instead assigns probability (9p−1)/8 to the exact four-query tree and (1−p)/8 to each of the nine immediate guesses. At least one guess is correct on every input. For p ≤ 1/9 uniform guesses suffice. [Odd.threeCurve](Parity.lean) proves the full curve max(0,(9p−1)/2) for 0 ≤ p ≤ 1 and r ≥ 2.

### Two omissions for d ≥ 2

[Odd.proper](Shadow.lean) proves that a nonempty family D of live d-sets with a known passing h-set has at least two more live h-sets than live d-sets. Write F for the live h-sets and N for the upper neighborhood of D. Every member of D has h extensions in F. The number of incidences from F to d-sets outside D is exactly h(|F|−|D|).

Choose adjacent h-sets b in N and t outside N by a single-element exchange. Write a for their common d-set and y for the element of t outside b. Then a is outside D. Let k be the number of d-subsets of b in D. Panel b contributes h−k missing incidences. Each of the k subsets c in D contributes a distinct further panel c ∪ {y} in F with a missing incidence. Removing the element of b outside a from this panel leaves a d-subset of t, hence outside D.

Choose z outside b distinct from y, possible since d ≥ 2. If a ∪ {z} belongs to N it has the missing incidence at a. Otherwise choose any c as above and use c ∪ {z} as in the previous paragraph. This extra panel contains z and omits y, distinguishing it from all earlier panels. We have counted at least h+1 missing incidences. Divisibility by h proves the claim.

### Coupled trees

[Odd.couple](Coupled.lean) fixes an h-set X, an (h+1)-set P, a d-set x, and an h-set Y distinct from X. No containment condition on P is needed. Query X. On failure scan d-sets with X as incumbent. On success query P. If P fails scan h-sets except X with incumbent P. If P passes use the chain sweep of [Width](Width.lean). This last branch uses at most W−2 further queries. The ordinary sweep bound is W+n−2h = W−1. To save one unit, at descent from h use strict shadow growth because P contains a passing h-set. In detail the sweep tracks C chains and highest remaining size j. Maintain budget |C|+j−h instead of |C|+j+1−h. Each positive removes a chain and each negative above h decreases j. At h a failure leaves at most |C|−1 live d-sets, by strict growth. At zero budget there is no live set at h and all smaller sets pass. This is the same invariant as sweepBudget with the proper-layer alternative in Width.strict.

Tree L skips x on the negative X branch. Tree U skips Y on the positive X, negative P branch. A first failure during either scan triggers complete descent. For L the two-spare lemma pays for descent. For U the proper-shadow lemma applies throughout the scan because X passed. A scan with no failures returns the incumbent. If this answer loses, the omitted panel is a minimum.

The two trees ask the same opening question. When X fails, L costs at most W and U at most W+1. When X passes, the bounds reverse. This proves a sum of at most 2W+1 queries on each fixed input. Adding worst-case depths separately would lose the saving.

[Odd.upper](Coupled.lean) uses five deterministic seeds. Assign weight 2p−1 to the exact tree and weight (1−p)/2 each to L, U, the guess x and the guess Y. Each tree and its matching guess together earn at least one success. The success mass is at least p and the expected cost is at most (2p−1)(W+1)+(1−p)(2W+1)/2. The proof uses fixed guesses throughout.

[two_paths.py](../research/uncertainty/two_paths.py) independently prices all deterministic trees on the scored inputs for n = 3,5 by integer recursion and enumerates proper shadows. It returns dual surplus one in both cases and shadow gaps one and two. The d = 1 exception concerns the shadow estimate.

## Five labels with one closed affine inequality each

This is a computer-assisted argument, separate from the Lean proof on the line. The input hides the coefficients. Constant inequalities are allowed. The following depths are deterministic, with feasibility allowed.

| Ambient dimension | Explicit lower family | Upper family | Exact depth |
|---|---:|---:|---:|
| 1 | See Half.lean | See Half.lean | 6 |
| 2 | 1,414 | 1,529 | 8 |
| ≥ 3 | 1,509 | 1,600 | 9 |

The columns count labelled inputs in bounding games. They do not purport to count all realizable inputs. For comparison unrestricted rank at least two costs 11.

**Plane.** Remove impossible constant rows as singleton conflicts. Replace tautologies by unused directions with no designated conflicts for the upper family. Rotate axes and rescale each nonzero normal to cᵢ(1,xᵢ), cᵢ = ±1. Sort slopes, preserve ties and reflect all signs if necessary. A minimal failure must support a positive circuit by Farkas and decomposition of nonnegative dependencies into extreme rays. A pair needs equal slopes and opposite signs. A triple needs distinct slopes and alternating signs. These are all possibilities by dimension. Enumerate arbitrary subsets of these circuits, allowing every permutation. This gives a superset.

For the lower family choose consecutive integer slope levels starting at zero and bounds in {−1,0,1}. Test every opposing pair by summing bounds. For i < j < k with alternating signs and strictly increasing slopes use multipliers (xₖ−xⱼ, xₖ−xᵢ, xⱼ−xᵢ). Retain exactly negative weighted sums. The circuit criterion proves every generated world is realized with no missing failures.

**Higher dimension.** Normal rank at most two reduces to the planar case. Otherwise the nonnegative dependency cone is pointed in dimension at most two, hence has at most two extreme rays. Include every antichain of at most two nonempty supports in the upper game. For a lower game in three dimensions realize any two incomparable supports by taking the kernel of the normal map from five multiplier coordinates to three coordinates to be the span of their indicator vectors. Each has a private coordinate, hence the nonnegative kernel is precisely their positive hull. Set all bounds to −1. A lone support of size at most four uses a simplex of normals summing to zero on that support and tautologies elsewhere, including the singleton case. Embedding preserves the games in higher dimensions.

**Decision check.** [five_rows.py](../research/uncertainty/five_rows.py) checks that the smaller game loses at depth one below the proposed answer and the larger game wins at the answer. A state is a bitset of remaining worlds. A common winner ends the search. Otherwise take an informative query and require both children to win with one less unit. Distinct forced answers need distinct leaves. Query order affects runtime only. This calculation uses integer arithmetic and trusts Python, the geometric reduction and the enumerator. Run the full audit separately from the lightweight tests. The larger search visits over a million states and needs substantial memory.

**Consequence for arbitrary n in the plane.** Cover pairs by edge-disjoint five-label blocks plus O(n log n) leftover pairs. Partition into five groups of size t, the largest integer ≤ n/5 coprime to six. Set aside fewer than 20 labels, charging their incident pairs as leftovers. Across groups indexed i = 0,…,4 use the blocks with positions a+ib modulo t for every a,b. Every intergroup pair occurs exactly once by invertibility of index differences. Recurse within groups, leaving pairs at sizes below five. Each recursion level leaves O(n) pairs. Test singletons and solve each block at depth eight, then check leftover pairs. Any singleton or pair found is resolved in order of size. If none exists, test the full panel and shrink a failure by deletion. Planar Helly ensures the resulting minimal conflict is a triple. Thus the depth is at most (4/5)C(n,2)+O(n log n). This leaves the general sharp complexity open.

## Reproduction boundary

Run from the root with the pinned Lean environment and Python 3.10+.

```sh
bash formal/check.sh
python -m pytest tests/test_middle.py tests/test_thin.py tests/test_optimal.py tests/test_width.py
python research/uncertainty/two_paths.py
python research/uncertainty/five_rows.py
```

These are internal checks. Independent priority review and reconstruction remain outstanding. Standard graph connectivity, Farkas duality, block packings and minimax recursion are prior techniques. The questions for review concern the exact query tradeoffs and their constructions.
