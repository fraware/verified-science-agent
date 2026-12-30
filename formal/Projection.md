# Which reports fail together as the uncertainty changes?

The questions “which reports conflict?” and “how much slack repairs them?” share one calculation when reports impose affine constraints. This note gives the real-valued theorems, the exact rational implementation and the assumptions that connect them.

## Two timing allowances

For [Table 1, run 4](Pairwise.md), increase the training ceiling by x seconds and the inference ceiling by y seconds. Keep both lower limits and all other intervals fixed. Assume x,y ≥ 0. For each panel below the feasible region is exactly

$$ B x + A y \\ge A B. $$

| Panel | A, training seconds | B, inference seconds |
|---|---:|---:|
| KL and both timings | 0.351210061325 | 0.000811586675 |
| Loss, KL and both timings | 0.446300069634 | 0.001170929488 |

Use the fractions in [Row.lean](Row.lean) for boundary decisions. The values above are rounded. The other three triples already fit at zero and remain feasible. Thus the region above or on the first boundary and strictly below the second is exactly where the full row is the only minimal conflict. The original observation lies below both lines. Changing a ceiling is a deterministic sensitivity analysis. It gives no estimate of timing noise.

For each panel, a supporting inequality gives the necessary bound. The two endpoint distributions attain (A,0) and (0,B) in excess coordinates. Give the first distribution weight min(1,x/A) and the second the remaining mass. Every fixed constraint survives, and the bound guarantees that the second excess is at most y. The proof uses all nonnegative real allowances, including zero and equality. See `segment`, `tripleFrontier` and `panelFrontier`. The generator [row.py](row.py) derives both training witnesses from the archived decimals. Lean independently checks the signs, normalization, support and exact arithmetic.

## Reusing one projection

Let each original row impose aᵢ·w ≤ bᵢ + dᵢ·p. Unknowns w are unrestricted real coordinates. Encode sign and mass constraints explicitly. The parameter p can have any finite dimension. A row is permanent or belongs to one report. A report can impose arbitrarily many rows. For an active set S, solve only the permanent rows and rows belonging to S.

Eliminating the unknowns gives pairs (H,g), with H a set of report labels and g an affine slack. The result is the following identity for **every** S and p.

$$
\\mathrm{Fits}(S,p) \\iff
\\forall (H,g),\\quad H\\subseteq S \\Longrightarrow g(p)\\ge 0.
$$

A zero coefficient keeps its row. Opposite signs produce a nonnegative linear combination that cancels one variable and takes the union of the two label sets. Both parents are active exactly when the union is active. For sufficiency, every active lower bound must lie below every active upper bound. A finite maximum lower bound works, or a minimum upper bound if there are no lower bounds. With neither, zero works. The argument includes conflicting permanent constraints, degenerate intervals, absent labels and variables bounded in only one direction.

[Projection.lean](Projection.lean) proves the step for arbitrary residual parameter types and composes steps and reductions in `Certified`. Its equivalence theorem quantifies over parameters and subsets. For affine inputs the parameter coefficients are propagated by addition and nonnegative scaling. The [Python implementation](../research/uncertainty/projection.py) stores a sparse combination of original rows for each retained inequality and checks exact cancellation. It reconstructs a feasible vector in reverse elimination order and checks all active input rows before returning it.

### A necessary and sufficient pruning test

Suppose D is a subfamily of C. At any p, D gives the same answer on **every subset** precisely when each row (H,g) of C is implied by D restricted to H. Necessity follows by asking the query H. Sufficiency follows because a solution for a larger active set satisfies all tests on H. Quantify this pointwise test over any chosen parameter domain. This is `pruneIff`.

A counterexample explains why the restriction matters. One report imposes 0 ≤ p − 1. Two others impose w ≤ 0 and −w ≤ p − 1 separately. Elimination gives the same inequality twice with supports {0} and {1,2}. Discarding either history preserves full-panel feasibility and corrupts a subset query. At p = 0 retaining just the second would even give the wrong minimum cardinality.

The implementation removes identical positive rescalings with redundant supports. For monotone shifts and p ≥ 0 it also removes always-satisfied rows and normalizes remaining slacks to c·p ≥ 1. A componentwise smaller c with a subset of the labels implies the larger one. This sufficient rule need not remove every redundant inequality. Signed queries use the unrestricted compiler. The optimized compiler rejects negative parameters.

### Minimal versus minimum

At fixed p all failing sets are the upward closure of the supports with negative slack. Inclusion-minimal supports describe every minimal conflict. A cardinality minimum among the violated supports solves the minimum conflict problem directly. A permanent inconsistency has size zero. For any proposed support S the exact region of minimality is

$$
\\left(\\bigcup_{H=S}\\{p:g(p)<0\\}\\right)
\\cap \\left(\\bigcap_{H\\subsetneq S}\\{p:g(p)\\ge0\\}\\right).
$$

This region can be nonconvex. The strict comparison on S and weak comparisons on proper supports are essential. See `minimum`, `scan` and `cell`. Minimum search scans the retained rows, with query cost linear in their total stored coefficient and support sizes up to tie breaking and exact arithmetic. Enumerating all minimal supports additionally uses inclusion comparisons. Preprocessing can be doubly exponential in the eliminated dimension. The implementation defaults to 250,000 generated pairs, raises an exception on overflow and gives no verdict in that case. The cap bounds pair generation, not integer bit length or total memory.

## When does a conflict saturate the dimension bound?

Work in **metric space**. Let A be the nonempty set of achievable vectors, typically the convex hull of the dataset vectors. Its affine dimension r is the rank of the differences from any fixed dataset vector. Let Fᵢ be convex report regions contained in A. For a minimal conflict S choose any wᵢ in A satisfying every report of S except i.

Every such family is affinely independent. Otherwise Radon's partition gives a point lying in the convex hulls of both parts. For any report, the part omitting its index lies wholly in that report region, forcing joint feasibility. Thus |S| ≤ r+1. Equality holds precisely when the deletion witnesses span A affinely. If one choice spans, every choice spans. The statement includes r = 0 and singleton conflicts. Merely exhibiting independent deletion witnesses without proving joint infeasibility is insufficient.

See `deletionIndependent`, `rankCriterion` and `tightIff` in [Compatibility.lean](Compatibility.lean). In particular the largest minimal conflict attains r+1 exactly when some such spanning family exists for a jointly infeasible subset. Equivalently, for the affine report model, a support of size r+1 must have a nonempty minimality region in the allowed parameter domain. For run 4 at 1 ms, four deletion witnesses force rank at least three. Four dataset vectors force rank at most three.

## Scope and prior work

- [Amenta](https://doi.org/10.1007/BF02574379) connects Helly bounds and optimization. The independence argument uses the Radon construction in [Mathlib](https://github.com/leanprover-community/mathlib4/blob/c44e0c8ee63ca166450922a373c7409c5d26b00b/Mathlib/Analysis/Convex/Radon.lean).
- [Gleeson and Ryan](https://www.math.ucdavis.edu/~deloera/MISC/LA-BIBLIO/trunk/RyanJennifer2.pdf) relate minimal infeasible subsystems to vertices of an alternative polyhedron. [Pfetsch, section 2.2](https://www2.mathematik.tu-darmstadt.de/~pfetsch/Publications/Pfetsch-Habil08.pdf#page=103) gives hardness results for minimum IIS. A single inequality per label already includes the ordinary problem.
- [Hooker](https://johnhooker.tepper.cmu.edu/consistencyIJCAI.pdf) treats projection as inference. [Cslib Frontier](https://www.cslib.io/cslib-frontier/CslibFrontier/Foundations/LinearAlgebra/Matrix/FourierMotzkin.html) documents formal work on Fourier–Motzkin elimination. Tracking derivation histories also predates this work.
- [De Kleer’s assumption-based truth maintenance system](https://www.dekleer.org/Publications/An%20Assumption-Based%20TMS.pdf) represents consequences across contexts by minimal supporting environments. [Conrad and Williams](https://arxiv.org/abs/1401.4606) propagate labelled temporal constraints across discrete choices. This precedent is particularly relevant to subset-sensitive redundancy. Here each context selects a set of reports and each consequence retains an affine function of continuous allowances.

The contribution here is a report-level application combining activation-sensitive pruning, parameter regions of minimality, dimension witnesses and exact reconstruction. No priority claim is made for elimination, the Radon argument, or support enumeration. The current review does not establish that the combination is new.

## Checking a minimum independently of the search

The optional verifier accepts a negative combination of original rows plus a finite family of feasible vectors. If the reported failure has size k, each (k−1)-subset of the requested panel must lie inside the labels satisfied by at least one vector. Every strictly smaller subset extends to that layer. For k = 0 the negative combination alone suffices. For k = 1 include the empty set to check that the permanent rows fit. The verifier derives coverage from the original rows. It never uses the elimination trace. See `coverMinimum` and `dualFailure`. The cost of this optional cross-check is combinatorial. Above 100,000 layer members the default verifier raises an exception.

From the repository root, an example with two reports and one adjustable bound is

```python
from research.uncertainty.projection import Projection, Row, certify, verify_minimum

rows = [Row(0, (1,), 0, (0,)), Row(1, (-1,), -1, (1,))]
model = Projection(rows, nonnegative=True)
proof = certify(model, [0])
verify_minimum(rows, [0], [0, 1], proof)
assert proof.failure.labels == {0, 1}
assert model.witness([1]) == (0,)
```

## Reproduction and limits

Run `bash formal/check.sh` and `python -m pytest -q tests/test_projection.py tests/test_joint_row.py` from the repository root. See [the source checks](Pairwise.md#reproduce) for archive verification. The run 4 projection generates 3,295 pairs, retains 2,511 terminal inequalities before orthant reduction and two after reduction. These counts depend on elimination order. They do not measure a speedup over other algorithms.

The Lean proofs verify the stated mathematical rules and concrete timing frontiers. Python, the numerical transcription, the archive mapping and compilation of the general certificates remain outside the kernel. A verified negative combination proves failure of its support. Proving minimum size also needs completeness of the projection or separate positive certificates for smaller sets. The tests compare the compiler against exact minimax enumeration. No external reproduction or prospective result is implied.
