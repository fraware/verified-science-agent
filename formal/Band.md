# A three-layer bound and a matching family of lotteries

[Subsequent results](OddFrontier.md) cover the universal expected endpoint, rational band and nine-label budgets 4–38. The verification boundaries below describe the earlier construction.

Write n = 2d+1, h = d+1, W = C(n,d), V = C(n,d−1), U = C(n,d−2). Assume d ≥ 2. A negative query means failure. The success value S(k) is the highest probability guaranteed on every valid oracle by a lottery of legal trees of depth at most k.

## Strengthened obstruction

For rank r ≥ d+2 and k ≥ 2,

    S(k) ≤ min(k/(W+1), 2k(k−1)/((2W+1)(k−1)+V+1)).

The second expression improves the original price by one in the denominator. The old general bound in [Seven](Seven.md) did not by itself prove the seven-label rational expression. The two expressions here cross at k = V+2. No matching formula of this form holds at every k. For example, at n = 5, r = 4, k = 2, four leaves can cover at most four of 33 unique answers, strictly below 4/27.

Put L = k−1. Use d- and h-defects each of weight L, (h+1)-defects of weight one, the threshold passing through h of weight L−1, the **additional threshold passing through h+1** of weight one, and feasibility of weight one. Defects at j pass exactly the panels of cardinality ≤ j except their designated j-panel. The added threshold is valid by the rank hypothesis.

The last defect layer, its own threshold and feasibility earn at most t+1 in t probes by the one-reference charge. Each leaf in the full game earns at most L. With only h and higher cases, depth t ≤ L earns at most (t+1)L. A query at h isolates at most one defect. A query at h+1 sends the last layer's remaining defects, its threshold and feasibility to the passing branch, worth at most t. On failure combine the h-defects with one extra case passing all panels through h. Use this estimate once for the designated (h+1)-defect and L−1 times for the threshold through h. Larger probes separate only feasibility. For the full family a query at h gives two branches each worth at most tL. A smaller query isolates at most one defect. A larger query releases at most t on passage, bounded by 2L for t ≤ k. Induction gives 2kL. Summing over randomized seeds proves the bound. See [Band.lean](Band.lean).

## Construction

The generator and exact verifier are in [band.py](../research/uncertainty/band.py). Let p be the displayed minimum and z = max(p, (V+1)p/(k−1)). The table applies for 3 ≤ k < W, with the transition adjustments below. A candidate is certified only if all depth and coverage checks succeed. A failed trial implies nothing about attainability.

Choose one pivot per rank above d. Ordinary pools omit that rank's pivot. The final pivot is at rank n in A, d+2 in B and C, d+1 in D. The two B and C rows differ on whether the first pivot is retained.

| Mode | Mass | Retained | Ordinary d | Ordinary d+1 | Ordinary d+2 |
|---|---|---|---|---|---|
| A | p | all pivots and feasibility | k−1 | k−2 | min(V−1,k−3) |
| B | (z−p)/2 | first pivot | k−1 | k−1 | k−1 |
| C | (z−p)/2 | none | k | k−1 | k−1 |
| D | 1−z | none | k | k | 0 |

For k = V+1, B and C take V−1 ordinary panels in the last column and reserve an unqueried pivot at d+3. Split off z−p mass from A, sacrificing the d+3 pivot on that mass and increasing the last ordinary count there to V−1. For k ≥ V+2 the B and C modes disappear. Below d use ceiling(p times layer size) ordinary panels. Above d+2, A has every ordinary panel. All other ordinary pools above d+2 are empty.

At 3 ≤ k ≤ V the expected ordinary counts plus retained pivots are k−(z+p)/2 on both middle layers and (k−1)z−p at d+2. These equal Wp, Wp and Vp respectively. The transition preserves the counts, and for k ≥ V+2 they become k−p, k−p and Vp.

Use the pivot and descending scan semantics of [Seven](Seven.md). A retained failed pivot becomes the fallback. On sacrificing it, reserve the final live panel one layer below. After all pivots pass use the specified default or reserve a final live panel on the last layer. No guess is treated as a passing query. Greedily test the live panel covering the greatest number of still-live panels one layer down, breaking ties by mask. A failure updates the fallback and descends immediately. A pass removes all subsets. The depth recurrence maximizes over both replies, even inconsistent ones. The cache keeps exactly the passed-panel information relevant to lower pools.

Each mode is averaged over the same number of deterministic variants and an independent uniform label permutation. The variant generator prioritizes subsets of the next pivot, then panels with many selected parents. The tests use exact rational masses. A singleton minimum is covered by the count calculation. For multiple minima on the two pivot layers d+1,d+2, condition on the pivot image. If it is optimal, count retention. Otherwise fix any two distinct minima. The two intersections with the pivot, their mutual intersection and the triple intersection determine their orbit under the pivot stabilizer. Check the fraction meeting the ordinary pool in each cell after averaging variants and modes. This suffices even for more than two ties. Below those layers use one fixed witness. Above them A covers every nonpivot and the retention mass is p, including at the transition. Feasibility has mass p.

### Scope of the computed matches

| Labels | Ranks for the strengthened bound | Checked caps | Rational segment | Linear segment checked here |
|---|---|---|---|---|
| 5 | ≥4 | 4–9 | 4–6 | 7–9 |
| 7 | ≥5 | 10–34 | 10–22 | 23–34 |
| 9 | ≥6 | 39–125 | 39–85 | 86–125 |

Five additional eleven-label trials passed at k = 168, 200, 330, 331 and 332. Reproduce each with Band(5).check(k, 1). These are isolated checks, with no interpolation across untested caps.

The existing near-cap result supplies the last two caps. The linear matches also apply at r = d+1 by restriction and the existing sharp cap bound. At nine labels the rational formula is 2k(k−1)/(253k−168). The construction gives no proof that every d admits the requisite pool orderings for U+3 ≤ k < W.

## Expected cost

[Break.lean](Break.lean) proves that a finite lottery attaining the affine lower bound must satisfy (V+2)p ≤ (W+3/2)p−1/2. [Pruned.lean](Pruned.lean) checks search programs by tracking remaining candidates for a strictly better answer. The failure branch keeps only smaller candidates. The passing branch drops subsets. A stop is accepted only with no remaining candidate. The soundness proof handles arbitrary ties by considering a minimum below the incumbent. Its insurance theorem mixes the checked program with individual omitted answers and a complete solver.

The expected-cost generator uses the A row at V+2 with **all** lower layers. Both middle layers have V+1 protected answers each. There are 2(W−V−1) omitted answers. Give each omitted answer and the paid tree equal mass at the endpoint. The lower bound forces equality there, and interpolation yields the whole upper interval.

| n | Paid depth | Omissions | Endpoint | Construction evidence |
|---|---|---|---|---|
| 5 | 7 | 8 | 1/9 | Lean |
| 7 | 23 | 26 | 1/27 | Lean |
| 9 | 86 | 82 | 1/83 | Exact program replay |
| 11 | 332 | 262 | 1/263 | Exact program replay |

The concrete Lean ground sets are initial segments of the naturals. [FiveSeed](FiveSeed.lean) and [Endpoint](Endpoint.lean) state attainability of the line iff the endpoint condition holds for p ≤ 1. This is the first departure going down from success one. It need not be the first positive-cost bend when increasing p from zero.

## Reproduction and trust

Run the following from the repository root with Python 3.10+ and Lean as pinned by the repository.

    python research/uncertainty/band.py
    python -m pytest tests/test_middle.py
    bash formal/check.sh

The full Python replay includes the larger expected trees. CI runs a smaller regression selection. The Python sampler assumes independent unbiased integer draws and shuffles. Its cost and correctness arguments use the stated scan invariants. [Cover](Cover.lean) proves a separate sufficient certificate criterion directly on Lean trees, with no validity quantifier in the ledger data. Its Boolean branch checks allow an equal-rank alternative to be returned on ties. The bound and ledger imply a conditional exact theorem. The Python orbit computations have not been reflected into ledger proofs, and the Python runtime has no Lean equivalence theorem. The two small expected programs are embedded and checked directly using kernel reduction. No external priority assessment is claimed.
