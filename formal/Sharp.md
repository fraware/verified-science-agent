# Exact randomization in the low-rank regime

We use the [subset oracle](Randomized.md). An input is a downward-closed family of passing subsets of an n-label ground set. Every failure contains a failure of size at most r+1. Queries return one bit. Output a minimum-cardinality failure or declare feasibility. Empty failures, ties and feasible instances are allowed. The oracle is fixed before sampling. Write W = C(n,r) for 1 ≤ r ≤ n/2.

## A sharp finite range

For r ≥ 2 put M = W − C(n−r−1,r), interpreting a binomial coefficient with insufficient elements as zero. For r = 1 put M = 4⌈log₂ n⌉. These are sufficient sample sizes. They need not be necessary.

For per-input success probability p in (0,1] the following two equalities hold.

| Objective | Sufficient condition | Exact minimum |
|---|---|---|
| Worst-input expected number of queries | M ≤ W+1−1/p | (W+2)p−1 |
| Maximum depth over all seeds | M+1 ≤ k ≤ W−1, where k = ⌈(W+2)p−1⌉ | k |

The lower bounds are [the path inequality](Mix.lean), which counts the extra success from a possible guess. The upper bounds below match it including the constant and the integer rounding. In particular, at every fixed p strictly between zero and one both equalities eventually hold whenever r = o(√n). Indeed, for r ≥ 2 the fraction M/W is bounded by r(r+1)/n by a union bound, and for r = 1 it tends to zero as well. This improves the previously known first-order limit in that regime. For 2 ≤ r ≤ n/2 the expected formula now holds throughout 1/(n−r) ≤ p ≤ 1. See [Middle.md](Middle.md) for the extension to middle layers, the boundary k = W and the five-row game. Small probabilities remain open in general. At p = 1 the original deterministic result applies.

### Protecting a prescribed family

For M ≤ m ≤ W choose m sets E of size r. For r ≥ 2 include every r-set meeting a fixed (r+1)-set A. Choose the remainder arbitrarily. Fix an r-set B inside A. Every panel B ∪ {i} has its entire r-shadow in E, since r ≥ 2. Every (r−1)-set has at least r+1 extensions in E, by adding an anchor label when disjoint from A or any unused label otherwise.

After a transcript, call a set live if it is not contained in any previous pass. Let D be the live (r−1)-sets and F the live members of E. Every live smaller set has all its extensions live. Double counting gives

    (r+1)|D| ≤ r|F|.

When F is nonempty this leaves a query for descending after the first failure. When F is empty, every smaller set passes. In particular, omissions at rank r never hide a smaller minimum. The same calculation works for any family satisfying the stated degree bound.

**Mode A** protects all inputs except possibly those with minimum size r and no minimum witness in E. It costs at most m+1. Use the star and deletion algorithm from [the width proof](Width.md), restricting the top scan to E. After u positive star probes the number of eliminated r-sets is at least ur+1 for u positive. On a first negative star reply, the remaining live members of E fit in the remaining budget. If all n−r probes pass, the full test and up to n−1 deletion probes fit too, since (n−r)r+1 ≥ (n−r)+n−1 for r ≥ 2 and n ≥ 2r. A negative probe at rank r starts the ordinary lower-layer search. If every selected candidate passes, the incumbent is correct whenever a solution was protected.

**Mode B** protects every minimum below r and each minimum in E or at one designated extra r-set outside E. It costs at most m. Scan E, descend on a failure and otherwise return the extra set. This mode gives no general guarantee for larger minima or feasibility.

At r = 1 pick any m singletons. Mode B tests those singletons and guesses the extra one. A singleton failure needs an empty test only if no earlier pass is known. In mode A first test the selected labels in disjoint pairs, with a final singleton if needed. If a block fails, test remaining uncovered selected singletons and descend as above. If every block passes, correctness is needed only when there are no failing singletons. Test the full set and use two binary searches to locate a failing pair. The first finds the first failing prefix and its last vertex. The second finds a partner among its predecessors. The budget is at most ⌈m/2⌉+1+2⌈log₂ n⌉ ≤ m+1. These searches still terminate within budget if an unselected singleton fails.

### Exact mixing

Relabel each mode by an independent uniform permutation. A fixed r-set belongs to a protected family of size h with probability h/W by transitivity and double counting. Ties only help, since one fixed minimum is enough.

* **Expected cost.** With probability p run A with mean sample size W+1−1/p, rounding randomly between adjacent integers. Otherwise guess a uniform r-set at zero cost. For a minimum of size r, success is at least [p(W+1−1/p)+(1−p)]/W = p. For every other input A suffices. The mean cap equals the lower bound.
* **Fixed budget.** With probability p use A with k−1 sets. Otherwise use B with k sets and one extra guess. At rank r the protected mass is [p(k−1)+(1−p)(k+1)]/W ≥ p. At all other ranks A alone suffices. The extra guess needs k < W.

For n = 6, r = 2, W = 15, M = 12 and p = 14/17, both costs are exactly 13. The [seed tests](../tests/test_thin.py) count incidences across all 720 permutations. [thin.py](../research/uncertainty/thin.py) uses a user-supplied random generator and rational coins. The mathematical guarantee assumes ideal uniform draws. This implementation deliberately rejects parameters outside the sufficient conditions.

### Verification boundary

[Thin.lean](Thin.lean) proves the degree construction, restricted descent, star credit, both protected strategies for r ≥ 2 and the weighted success reduction. [Balance.lean](Balance.lean) proves exact expected cost from the seed coverage, mass and cost inequalities. Uniform permutation counting, the rounding construction, the sampled rank-one adaptation and the asymptotic corollary are mathematical arguments here. The Python program is tested separately.

## Finite expected-cost games and certificates

[expected.py](../research/uncertainty/expected.py) computes whole cost curves as maxima of affine functions. For independent nonnegative success prices a and cost prices b with sum b = 1, every strategy with success p and expected cap c satisfies

    c ≥ (sum a)p − max_T [a · hits(T) − b · lengths(T)].

The maximum ranges over deterministic trees. At any remaining set of worlds one either stops and takes the best common output reward, or pays the total remaining fee and combines the best replies on the two children. Constant splits are dispensable because fees are nonnegative. Every useful split reduces the number of possible worlds on both branches. Orbit averaging preserves the worst-case requirements. A floating LP proposes a support. The program resolves its active equations over the rationals, checks the primal mixture pointwise on orbits, and prices the dual by integer recursion. An intersection of two supports that attains the primal value closes the adjacent segments by convexity. Failure to close stops the audit.

At n = 3 and r = 1 the exact curve is the maximum of 0, (128p−16)/33, (47p−6)/12 and 5p−1. At r = 2 it is the maximum of 0, (9p−1)/2 and 5p−1. At p = 2/3 the values are 7/3 and 5/2. In particular equality in the path lower bound is not universal.

[Cert.lean](Cert.lean) implements rational primal and dual checks for explicitly indexed finite games. The dual recursion bounds all permitted trees, including trees deeper than the number of worlds when the pricing horizon reaches that count. At smaller horizons it bounds all trees within the cap. The primal checks its actual maximum depth even for a saturated horizon. These results cover real mixed competitors. A four-seed example checks success 3/4 at depth two on all six two-label worlds, and rejects two strictly stronger claims. The concrete Boolean examples use executable guards. The general theorems use the kernel. The Python LP bases and the complete numerical tables are outside that proof.

## Direct search and uniqueness

[Direct.lean](Direct.lean) runs a Boolean oracle directly, records the query list, and proves legality, length at most W+1 and correctness in the high regime and for r ≥ 2. Here the general definition is W = C(n,min(r,⌊n/2⌋)). A retained list of positive queries induces the live sets. The program generates one layer at a time and may regenerate a layer on each query. [Binary.lean](Binary.lean) covers rank one for n ≥ 20. [Prefix.lean](Prefix.lean) interprets the finite plans in [Pairs.lean](Pairs.lean) for rank one and 4 ≤ n < 20. The executable dispatcher and its theorem searchSpec now cover n ≥ 2 and r ≥ 1. There is no verified translation of the Python source or machine-code cost proof.

[Unique.lean](Unique.lean) proves that a unique minimum promise with feasibility allowed costs exactly W+1 for n ≥ 2 and r ≥ 1. Follow the threshold oracle accepting through d = min(r,⌊n/2⌋), even if it is outside the promise. Every unasked d-set gives a promised completion with that unique answer. At least one larger query is necessary to distinguish feasibility from a single hidden (d+1)-failure. If one d-set remains untested and only one larger question was asked, hiding a (d+1)-failure inside that question also agrees and forces a different output. This proves the extra query without assuming correctness on the reference path.

## One affine inequality per report

[Half.lean](Half.lean) proves exact cost n+1 on the line for n ≥ 2, including constant contradictory inequalities. The adversary assigns each label a component and a bit. Each component can still flip both colors simultaneously. An unprotected label may instead be an impossible row. If a question touches just one component-color pair, answer yes and protect that cell. Otherwise choose two different cells and force opposite colors, merging components if necessary. At most one component disappears, and the number of protected cells cannot increase on a negative reply. Every completion is realized by rows x ≤ 0, x ≥ 1 and 0 ≤ −1. A leaf must protect every label. It also needs at least one two-color component, since otherwise the full panel can be made feasible or infeasible by flipping components. Counting protected cells and remaining components proves the bound. The upper direction proves the two-row obstruction directly.

For general dimension d there is a sharp finite recurrence. Enumerate antichains of nonempty minimal failures through size d+1. Retain one exactly when there exist n shared rows, a feasible point for every maximal passing set and a nonnegative Farkas multiplier vector for each minimal failure giving zero normal and constant −1. This is a finite existential real formula. Maximal passes and minimal failures suffice by monotonicity. For the surviving worlds X, return zero if some answer wins on all of X. Otherwise take one plus the minimum over informative questions of the maximum of the two recursively restricted values. Induction on |X| proves equality. This characterization by finite optimization leaves the symbolic dependence on n,d open.

[single_row.py](../research/uncertainty/single_row.py) evaluates this recurrence through n = 4. A basis of independent normals is transformed to coordinate vectors and translated to threshold zero. Remaining thresholds normalize by positive scaling. A minimal failure of size h needs normal rank h−1 by Helly in its span and positive dependence. Its normalized multipliers are strictly positive. Cases of higher ambient dimension stabilize at n−1, since n independent rows are jointly satisfiable. Constant rows are permitted throughout.

| n | d | Realizable labelled worlds | Depth |
|---|---|---|---|
| 2 | 1 | 5 | 3 |
| 3 | 1 | 17 | 4 |
| 3 | 2 | 18 | 4 |
| 4 | 1 | 83 | 5 |
| 4 | 2 | 112 | 7 |
| 4 | 3 | 113 | 7 |

The table trusts the nonlinear real solver and exhaustive game code. No general equality W+1 in higher dimension is inferred.

## Reproduction and priority

Run from the root with Lean 4.19 and the pinned mathlib revision. For numerical experiments use Python 3.12, SciPy, SymPy and z3-solver. The full expected-cost curve audit is expensive. Each game is independent.

```sh
bash formal/check.sh
python -m pytest tests/test_thin.py tests/test_optimal.py tests/test_width.py
python research/uncertainty/expected.py
python research/uncertainty/single_row.py
```

[Lovász and Recski, Theorem 9](https://dml.cz/bitstream/handle/10338.dmlcz/701272/WSAA_10-1982-1_18.pdf) precedes the hidden middle-layer construction. [Selection of few minimal sets](https://eccc.weizmann.ac.il/report/2014/031/) concerns inclusion-minimal solutions. [Finding a Hidden Edge](https://arxiv.org/abs/2207.02344) studies edge queries with a different output and adaptivity model. Double counting, symmetrization, Bellman recursion, linear programming and the alternatives for linear inequalities are standard. The constant-term matching construction, the uniqueness completion argument and the one-row adversary merit specialist comparison. A targeted search does not establish priority. No independent reproduction is claimed.
