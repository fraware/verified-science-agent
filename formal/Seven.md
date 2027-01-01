# Seven labels and the first departure from the high-success line

[Three-layer update](Band.md) strengthens the general bound by adding one threshold, proves the seven-label expected breakpoint in Lean and extends the construction to nine labels.

Write S(k) for the largest worst-input success at depth k. Use the hereditary model in [OddCaps](OddCaps.md), including feasible instances and arbitrary ties. For any requested probability the fixed complexity is the least k with S(k) ≥ p. The entries below combine mathematical reductions and exact finite calculations. They are not end-to-end Lean theorems.

## All intermediate values at n = 7

| k | r = 4 | r = 5 | r ≥ 6 |
|---|---|---|---|
| 4 | 40/389 | 60/601 | 30/301 |
| 5 | 5/37 | 60/461 | 120/923 |
| 6 | 66/401 | 240/1511 | 10/63 |
| 7 | 224/1157 | 210/1121 | 420/2243 |
| 8 | 8/36 | 96/445 | 168/779 |
| 9 | 9/36 | 72/295 | 112/459 |
| 10–22 | k/36 | 2k(k−1)/(71k−49) | 2k(k−1)/(71k−49) |
| 23–33 | k/36 | k/36 | k/36 |

The rational expression also gives the r = 5 entry at 9. The earlier results give 2^k/N at 0–3 and k/36 at 34–36, with N the answer count (121, 128, 129 respectively). For larger budgets the value stays one.

## A general intermediate obstruction

Let n = 2d+1, d ≥ 2, h = d+1, r ≥ h, W = C(n,d), V = C(n,d−1), k ≥ 2. A j-defect passes just the panels of size at most j except one designated j-panel. Use all d- and h-defects, weight L each. Also include the threshold failing from h+1 on with weight L−1, feasibility with weight one and V single-answer cases at h+1 with unit weights.

* When r ≥ h+1 use (h+1)-defects. Set B(t) = t+1.
* Otherwise use the oracles failing exactly on supersets of a designated (h+1)-panel. Their complements have size q = d−1. Set B(t) = B_q(t), where B_0(t) = 1 and B_j(t) = 1 + ∑_{i=0}^{t−1} B_{j−1}(i) for j ≥ 1.

Take L = max(B(k−2), B(k−1)/2). Then

    S(k) ≤ 2kL / ((2W+1)L + V).

Indeed, with just the unit cases and feasibility, at most B(t) answers can be won in t tests. For defects each useful probe isolates at most one case on one side. In the complement model a failure means the hidden complement contains the entire omitted set. A nonconstant probe requiring a new label leaves at most j−1 free labels on failure, without feasibility, and at most j on passage. When no free label remains and feasibility has been removed the answer is unique. A test isolating feasibility costs one step and adds at most one. This proves the recurrence by induction, including arbitrary surviving subfamilies.

Every leaf earns at most L since only the threshold can share an answer with a unit case. With only h-defects and the higher cases, depth t ≤ k−1 earns at most (t+1)L. A probe at h isolates at most one defect. A higher probe leaves only unit cases and possibly feasibility on passage, worth at most B(t−1) ≤ L. A lower probe is constant. The same bound holds for d-defects plus a single h-defect by isolation. For the full family depth t ≤ k earns at most 2tL for t ≥ 1. At one test use the leaf bound. At h the two branches each earn at most tL by the preceding bounds. Below h at most one case splits off. Above h the passing branch earns at most B(t−1) ≤ 2L. Apply induction to the other branch. Dividing by total weight proves the claim.

Thus for r ≥ h+1 the positive-depth line k/(W+1) is impossible for 2 ≤ k < V+2. At seven labels the strengthened bound in [Band](Band.md) is sharp throughout 10–22, also at 9 for r = 5. The bound just proved here is weaker by one unit in its denominator. For r = 4, B(t) = 1+t(t+1)/2. At k = 4 add all 21 two-defects of weight L. The resulting bound is 10L/(92L+21). The extra layer is checked by the integer recurrence edge_upper. Its state tracks surviving defect counts, threshold, feasibility and a graph classified as empty, a substar or arbitrary. A query at 5 or 6 cuts off at most a star and leaves at most the original graph on passage. A full query sends all edges to failure. A star state never contains feasibility. A smaller query splits by defect layer and isolates zero or one matching panel. Allowing unattainable splits only increases the bound. The recurrence independently verifies all four improved prices at 4–7. The remaining prices are independently upper-bounded by seven_check.py.

## Construction and verification

[Programs](../research/uncertainty/seven_plans.json) store rank, budget, weight, final pivot level, bit flags, pivot masks and ordinary pools in ascending layer order. [Interpreter](../research/uncertainty/seven_plans.py) uses a uniform ticket with the common denominator and an independent uniform label permutation. Exact probabilities assume ideal uniform draws. The Python RNG is caller-supplied. The same branching code maximizes calls over both responses, including inconsistent transcripts. Its cache drops the incumbent in that calculation because the incumbent is only returned at leaves.

Probe the consecutive pivots starting at four until failure. A retained failing pivot is the fallback. Otherwise reserve the final live panel one layer below as a free guess. Following all passes the flags select a free next pivot, feasibility or a final ordinary guess. Scan downward, removing subsets of passing panels. On failure replace the incumbent and go directly to the next lower layer. Reserving a guess skips only the last live member of the initial scan layer. The order favors panels clearing the most still-live members one layer below.

A chosen minimum cannot be cleared. Below its layer all tests pass. On its layer a different failure is equally good. Thus a minimum in an ordinary pool guarantees success unless the same-layer pivot is itself a minimum and is sacrificed. A retained pivot that is a minimum always suffices. For k = 4 a sacrificed triple 7 is tested after the first pivot fails in some modes. All ordinary triples there lie inside that pivot. If triple 7 passes, the ordinary triples are still searched. If it fails, a pair is reserved. The tie check on triples ignores those modes entirely for two or more solutions.

For one solution use the ordinary count plus the retained pivot indicator divided by layer size. For ties fix any two witnesses. Conditional on the pivot landing among the minima use the retention mass. Otherwise count the probability of hitting either witness conditional on the actual pivot image. The pivot intersections, mutual intersection and triple intersection specify all eight Venn region sizes up to interchanging witnesses. Equal cells are related by a label permutation fixing the pivot. Thus counting pairs in each cell is exact. This avoids assuming two-transitivity. Layers without pivots need only a single fixed witness.

At r = 4 a passing five-pivot permits a special continuation. At k ≥ 8 probe six successive six-sets omitting distinct vertices. After a negative reply some five-subset must fail by the rank promise. Scan all still-live such panels with a final free guess, then resume below. Six positive replies cover every five-set. For k < 8 use the schedule in the interpreter. Write the five-pivot as the complement of the first and last vertices. Test the first k−2 stars. At the first failing star i (zero-based), scan k−2−i prescribed incident edges, reserving the last. After all passes use feasibility or the final edge. In every continuation resume the lower scan, including when the reserved edge is wrong. At minimum five the entire input response on larger sets is determined by the nonempty graph of minima. The checker enumerates all 2^21 graphs modulo adjacent transpositions and counts all 5040 relabelings per representative with bit vectors. Its canonical vertex order is equivalent for every pivot by relabeling. At smaller minima the ordinary coverage argument applies regardless of star responses.

## Expected cost, scanning downward from success one

In every odd game above, equality in the lower bound (W+3/2)p−1/2 for positive p implies

    p ≥ 1 / (2(W−V−1)+1).

Here is the necessity argument. There are finitely many distinct legal probes. Remove repeated probes on each path, then optimize over the finite simplex of reduced trees. Thus an infimum on the line is attained. Use the 2W+2 references of [Odd](Odd.lean), namely the d- and h-defects, feasibility and the threshold failing from h+1. Write Q_j for the threshold passing through j. The sum of successes on those references plus success on the all-failing input is at most the sum of calls on Q_d and Q_h plus one. For a nonleaf the reference sum alone is at most that sum of calls. On equality every positive-weight tree saturates the first inequality and each priced input gets exactly p. Every nonleaf must solve the all-failing input. A leaf must solve a reference or the all-failing input. In particular it cannot solve any (d−1)-defect. Hence the nonleaf mass is exactly p, and every nonleaf solves every input with unique minimum of size d−1.

Fix such a nonleaf. Its root must have size h. Otherwise Q_d and Q_h agree and the opposite branch contains at most one reference. Saturation forces the common branch to be a leaf by the strict nonleaf bound. For root size at most d, two distinct (d−1)-panels outside the root's down-set give principal failures passing the probe. For size above h all (d−1)-defects fail it. Both alternatives contradict a common leaf.

On root failure the references are the root h-defect and every d-defect. The reference count won on this branch is at most calls on Q_d below the root plus one, by following Q_d and charging at most one separated reference per probe. The passing branch has the analogous bound for Q_h. Both bounds must be tight. Thus the next probe on failure must separate a reference, either a d-panel or another h-panel. Such a probe exists since all (d−1)-defects reach this node. On Q_{d−1} both initial probes fail. At least V−1 distinct (d−1)-queries are necessary on this path since each distinguishes at most one defect from Q_{d−1}. If there are only V+1 total calls, all remaining calls are these V−1 queries and the leaf must guess the missing defect. For a second probe of size d the separated d-defect follows this very path and is lost, contradicting tightness. For a second probe of size h all d-defects follow this path and none is won, again contradicting tightness. Consequently Q_{d−1} costs at least V+2 per nonleaf. Comparing (V+2)p with the line proves necessity.

For n = 7 the interpreter checks a depth-23 tree retaining all pivots, all ordinary panels outside the two middle layers and exactly 22 panels including pivots on each middle layer. It solves every input with any retained minimum and feasibility. Mix it with each of the 26 omitted answers as separate leaves, all 27 entries equally likely. The cost is at most 23/27, precisely the lower bound. Interpolate with the complete depth-36 solver. This proves that 1/27 is the exact lower endpoint of the high-success linear interval for every r ≥ 4. The earlier five-label seed similarly makes 1/9 sharp. This does not determine every segment below these endpoints. The zero-cost endpoint is 1/N.

## Replay and scope

Run with Python 3.10 or later, assertions enabled, from the repository root.

    python research/uncertainty/seven_check.py
    python research/uncertainty/seven_plans.py

The expected-cost equality analysis now has a [Lean proof](Endpoint.lean). The finite fixed-cap reductions and the transfer from slot counts to concrete programs still use mathematical arguments. [Orbit](Orbit.lean) and [Scan](Scan.lean) address averaging, pivot fibers, tree execution and single-layer coverage. They do not reflect the JSON, prove the Python implementation equivalent, or instantiate the complete seven-label theorem. The general upper obstruction lacks a universal matching construction. For independent replication, reconstruct the prices before reading the programs, implement a separate interpreter and check the graph orbits by a different canonicalization. No independent specialist assessment is claimed.

The comparison set includes [Lovász and Recski](https://dml.cz/bitstream/handle/10338.dmlcz/701272/WSAA_10-1982-1_18.pdf) on matroid oracles and [Janota and Marques-Silva](https://doi.org/10.1016/j.artint.2016.01.002) on selection for monotone predicates. The distinctions to assess are minimum cardinality, exact worst-input probabilities and the equality condition on multiple reference paths. Priority remains open.
