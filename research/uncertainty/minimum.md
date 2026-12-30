# Reproduction notes for conflict search and pooled divergence

[Proofs and scope](../../formal/Minimum.md) · [Test cases](../../tests/test_minimum.py) · [Smaller exact LP and alternative-polyhedron comparison](regions.md)

Run from the root with Python 3.10+ and the pinned Lean environment.

```sh
python -m pytest -q tests/test_minimum.py tests/test_regions.py tests/test_projection.py tests/test_joint_row.py
bash formal/check.sh
```

The tests cover all 168 antichains on four labels, including an empty conflict and a feasible full panel. They check both extrema by direct enumeration and the rank-bounded search separately. Five labels yield 28 polynomial systems across dimensions one through three, each compared with exact rational projection on all 32 subsets. At 48 labels the tests exercise the tight counts and both early and late failure branches. The signed minimizer is checked on 40 seeded systems with eight subsets and a 25-point grid in addition to its own two-way implication tests. Grid agreement alone would be insufficient.

## Pooled predictions (P0.2.14)

[divergence.py](divergence.py) accepts strictly positive rational probability vectors Pᵢ,Qᵢ on the same categories. It asks whether some shared simplex weights w place KL(Σ wᵢPᵢ ‖ Σ wᵢQᵢ) inside a closed band, in nats. Convex combinations here model pooling distributions. To model counts, supply the appropriate sample weights or constrain the domain separately. The current search ranges over the full simplex. It does not reconstruct missing per-sample predictions from aggregate KL numbers.

For positive x and rational a,b with 0<a, aᴺ≤x≤bᴺ and b>0, bracket log x between N(1−1/a) and N(b−1). The code finds adjacent dyadics by integer comparisons, using the reciprocal if necessary. Exact equality at one uses log 1=0. Powers cost memory and time. A fixed power leaves residual uncertainty even at a point.

Over each simplex cell enclose each x log(x/y) by coordinate ranges and sign-aware multiplication. Sum the upper and lower bounds. Strengthen the lower endpoint by zero and the minimum over vertices of the sum of affine minorants

    x log a + x − a y ≤ x log(x/y).

Here a is the ratio at the cell centroid and log a is rounded down by the rational bracket. The affine minimum is attained at a vertex. The zero lower bound follows from a=1 and normalization. Reject a cell only on strict separation. A vertex enclosure contained in the band gives a witness. Otherwise split a longest edge in weight space and continue. Both children cover the parent because the lighter endpoint mass transfers twice to the midpoint, leaving the mass difference at the heavier endpoint. Unfinished cells yield unknown. No completeness or convergence claim applies to this finite budget.

For (0.9,0.1) and its reversal against two uniform references, either single distribution exceeds 0.25 nats. Their equal mixture has zero divergence. This example separates pooling from averaging KL. The tests also compare rational log bounds against high-precision decimal arithmetic. [Lean](../../formal/Divergence.lean) checks log bounds, the tangent and its sum, coordinate products, sum exclusion and the midpoint identity. [Subdivision.lean](../../formal/Subdivision.lean) implements a separate verified rational traversal. For a positive ratio x, it starts with endpoints min(1,x), max(1,x), then bisects using the exact rational power test with exponent k+1. The proof checks enclosure at every step and an exact factor of two in root interval width per step. The log bounds still have residual error at fixed exponent.

The Lean cell has a finite nonempty vertex type and a finite category type. A Boolean coordinate selects the two distributions. The same real simplex weights apply to both. The algorithm bounds all coordinates, sums term intervals, tests strict exclusion and checks for a vertex inside the band. Each split replaces one endpoint with its midpoint in each child. Both weight transformations are verified, giving equality between the parent mixture set and the union of the child sets. Arbitrary supplied schedules work, with repeated endpoints returning unknown. Recursion is bounded by depth and has exponential worst-case cell count. The theorem correct proves that yes implies an actual mixture, no excludes every mixture, and unknown makes no assertion. It covers finite positive inputs even without normalization. Interpreting the sum as KL assumes both sides are probability distributions. The executable returns a verdict. The existence of weights is a proposition.

Three execution guards exercise the reversed distributions above, with an unresolved root, a midpoint witness after one split and an excluded high band. The Python path uses an integer dyadic search, tangent tightening, longest-edge subdivision and a cell budget. These optimizations are outside the Lean theorem. Neither path claims exact decision at every boundary.

## Industrial LP and IIS trials (P0.2.15)

Use an isolated Python 3.12 environment. The optional native libraries stay outside regular CI.

```sh
python -m pip install highspy==1.16.1 pyscipopt==6.4.0
python research/uncertainty/industry.py > graph-replay.json
python research/uncertainty/weighted_iis.py > weighted-replay.json
```

Both solvers have a one-thread setting, silent output and one discarded warm-up per family. HiGHS uses IIS strategy 4. SCIP uses generateIIS. Timings use wall time, exclude model construction and include native solve, then extraction with result conversion. Three shuffled trials per shape give descriptive measurements on a shared x86-64 executor. Performance comparisons across hosts, conclusions about typical solver behavior and claims of speed superiority are unwarranted.

### Difference constraints

[Generator](industry.py) · [Raw output](results/industry.json). Each run stores returned size, LP milliseconds and extraction milliseconds. Each graph has disjoint directed cycles plus a path. Edges impose xᵢ−xⱼ≤b with unrestricted potentials, one b=−1 per cycle and zero elsewhere. A full cycle contradicts telescoping. Deleting any edge on each cycle leaves paths with feasible potentials. Exactly the planted cycles are minimal failures. The functional-graph comparator reads the same rows, identifies all negative cycles and takes the shortest. Its timing includes graph construction and uses the outdegree restriction. It has more information than the query algorithm.

All 36 LP decisions and IIS sets matched this structural oracle for infeasibility and inclusion minimality. With only a three-cycle both returned size three in all trials. With disjoint cycles of lengths 2, 5 and 11, the following are sizes in seed order.

| Rows | HiGHS | SCIP | Minimum |
| ---: | --- | --- | ---: |
| 64 | 2, 2, 2 | 2, 2, 2 | 2 |
| 256 | 5, 2, 5 | 2, 2, 2 | 2 |
| 1024 | 2, 2, 2 | 2, 2, 2 | 2 |

### Shared weights

[Generator](weighted_iis.py) · [Raw output](results/weighted.json). The two timing columns in each ms array are solve and extraction. With d weights on the simplex and n dense reports, plant (2d−1)wᵢ≥2 for every coordinate using different row offsets times Σw=1. The sum is impossible. After deleting report i, assign 1/(d−1) to every other coordinate. All remaining reports pass. The program checks these witnesses using integers. Extra seeded rows pass everywhere on the simplex. Their redundancy makes this an easy controlled benchmark. The simplex is a permanent condition and is removed from the reported IIS index set.

Both solvers found exactly the planted reports on all 18 trials across (n,d)=(64,4),(256,8),(1024,16). Median extraction time at the largest shape was 1062.9 ms for HiGHS and 7058.2 ms for SCIP. The graph and simplex families are synthetic. These are control cases for semantics and scale, with no external reproduction, prospective observation or claim of industrial workload representativeness.
