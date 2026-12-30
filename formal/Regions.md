# Minimum representations and the cost of recovering every conflict

A report contributes one label and possibly several inequalities. A query specifies a set of labels and an uncertainty parameter. Activating fewer labels preserves feasibility. The minimum representation depends on the permitted form of a rule. The query model also matters. Reading the coefficients gives information unavailable from a feasibility bit.

## An executable compiler

[Projection.lean](Projection.lean) contains a rational implementation in `VSA.Compiler`. Given dimension n, each input row has a finite label set, rational coefficients indexed from 0 to n−1, and a function returning an exact rational right-hand side for the supplied parameter. Coefficients above n−1 are ignored. The parameter type is arbitrary. With label set S the row is active exactly when its labels lie in S. The compiler eliminates the last variable each round and unions the labels of each pair. The terminal program tests all active residual slacks.

`Compiler.correct` proves that the Boolean returned by `accepts (compile n rows) S p` equals true if and only if a real solution exists. The proof bridges the actual list filters and joins to the real one-step elimination theorem, reconstructs the missing coordinate and inducts on the number of eliminations. The program does not call an LP solver or convert to floating point. The reference compiler keeps redundant intermediate rows. Large systems can exhaust time or memory.

[compiler_fixture.py](compiler_fixture.py) derives run 4 inputs from pinned bytes. Lean evaluates cases on both sides of each timing threshold, including a simultaneous repair. These executions test the instance. The universally quantified proof covers typed inputs. JSON parsing, the mapping of experiments to reports, the Lean runtime and the independent optimized Python implementation are separate trust boundaries.

## Two notions of minimum

Let R(S,p) mean that panel S fits at p. A rule consists of a support H and a predicate g. It requires g(p) when H is contained in S. Define

- G(H), the set of parameters where H fits.
- D(H), the set where H fails and every proper subset fits.

**Local cover theorem.** A family is exact for all queries precisely when each predicate accepts all of G(H) at its own support, and at every point of D(H) at least one predicate with exactly that support rejects. Necessity follows by querying H and all its proper subsets. For sufficiency, any failing query contains a minimal failure. These local conditions are independent across supports. The unrestricted minimum is therefore exactly the number of supports with nonempty D(H). A canonical predicate for each is R(H,·). This counts rules, with no restriction on evaluation cost or predicate description length.

With a restricted test language, the minimum is the sum over H of the minimum number of admissible rejection regions disjoint from G(H) covering D(H). This also specifies when a finite answer exists. See [Regions.lean](Regions.lean), especially `forced`, `canonical`, `minimum` and `localCover`.

### A computable affine minimum

For p in the nonnegative orthant, take a finite representation with nonnegative slopes. Normalize each nontrivial row to a·p ≥ 1. The zero normal includes permanent impossibility. [regions.py](../research/uncertainty/regions.py) removes a row only when the other rows on subsets of its support imply it. Its strict-margin search is exact. Given a violating point satisfying the other rows, move a sufficiently small distance in the all-ones direction. Every other nonconstant test is now strict, and the violation persists. A competing impossible row already rules out such a point.

Irredundancy usually establishes only a minimum among deletions. Here there is a stronger certificate. For each survivor retain a point violating that row and satisfying every competing test on subsets of its support by a positive margin. Shrink the common margin to the smallest such value. Move each point upwards until its own deficit equals that margin. A zero normal needs no movement and is the only survivor on that support. For any two different survivors on the same support, their midpoint now fits that support. Any one affine test rejecting both endpoints must reject the midpoint. Different minimal supports already require distinct tests. Hence the number of survivors lower-bounds the size of **every** equivalent representation with one conjunctive support and one affine inequality per rule, including replacements with signed slopes. This argument also holds for tests with midpoint-closed rejection regions. See `packing`.

The independent checker verifies every deletion via a convex combination of normalized retained normals dominated componentwise by the deleted normal. See `combination`. It enumerates small exact linear systems for those multipliers, then checks the violating points and pairwise midpoints. Both searches have explicit work limits. Failure to complete a search gives no minimum verdict.

For example, the tests x ≥ 1, y ≥ 1 and x+y ≥ 2 on one support are pairwise incomparable under coefficient dominance. The third follows by averaging the first two. Points (0,2) and (2,0) force at least two affine tests, whereas one unrestricted predicate suffices. For the archived run 4 case, the two distinct supports already force two rules in either model.

## Sharp exponent at fixed effective dimension

Fix one parameter value. Let n be the number of labelled convex report regions and r their effective ambient affine dimension. Put k = r+1. Assume an oracle returns only the feasibility bit of a chosen subset. The task is to recover the entire feasibility function, or equivalently every inclusion-minimal conflict.

Helly gives an upper bound of

$$\sum_{j=0}^{\min(k,n)} {n \choose j}$$

queries, including the empty panel if permanent feasibility is unknown. The same count bounds the number of distinct supports which can ever be minimal over an arbitrary family of parameter values with a common rank bound. It does not bound the number of facets per support. See `Regions.sizeBound` and `Oracle.recover`.

**Matching lower bound in order.** Use k nonnegative coordinates summing to k, a simplex of dimension k−1. For each coordinate, create m labelled copies of the constraint that its value is at most zero. A query fails exactly when it touches all k groups. Each choice of one copy per group is a minimal conflict. There are m^k such choices.

For any particular choice, raise the upper limit to one on just those k reports. The selected transversal now fits at the all-ones point. A set missing a group fits as before by putting all mass in the missing coordinate. Any other set meeting all groups includes an unchanged constraint, forcing one coordinate to zero while every coordinate is at most one. Its sum cannot reach k. Thus exactly one answer changes. The example uses linear constraints on ordinary probability weights after dividing every coordinate by k.

An exact deterministic learner on the baseline must therefore query every transversal. If it skipped any one, the corresponding alternative would generate the same transcript, including adaptive decisions. Taking m = floor(n/k) and padding with tautologies proves **Θ(n^(r+1))** worst-case bit queries for fixed r. The same exponent holds for the maximum size of the explicit conflict list. The lower bound even applies if all singleton and lower-order answers are provided for free when k > 1. See `Oracle.baseline`, `flip`, `different`, `queryLower` and `Regions.transversals`. The finite inequalities and the distinguishing-transcript condition are machine-checked. The asymptotic conclusion and adaptive transcript argument are mathematical consequences. The statement concerns full recovery, without asserting this cost for finding one conflict or for an algorithm reading the coefficients.

For explicit affine input of M inequalities in r unknowns, the normalized alternative polyhedron is y ≥ 0, Aᵀy = 0, Σy = 1. Its vertices have at most r+1 positive entries by linear independence of the corresponding augmented columns. Enumerating all such supports takes O(M^(r+1)) small systems for fixed r, plus input handling and output materialization. At fixed coefficient bit length and parameter dimension this counts arithmetic operations. With large rationals the bit costs matter. Farkas separation and nonnegative prices ensure a failed subsystem has a violated vertex supported inside it, since setting the inactive prices to zero defines a face. This is the rationale for `alternatives`. Its implementation is independently tested, not kernel-certified. Fourier–Motzkin preprocessing has a different worst-case cost.

## Pooled and correlated models

`pooled` compiles bounds on a ratio of two weighted sums with strictly positive component denominators. For RMS it takes nonnegative squared-error sums, positive counts and nonnegative endpoints, then squares the endpoints exactly. At equal weights, pooling 0/1 and 9/9 gives 9/10. Averaging the two ratios gives 1/2. Rejecting zero denominators avoids a spurious cross-multiplication identity. The Lean results are `pooledWeights` and `squareBand`.

For p = c + Fz, where the coordinates of z lie in [−1,1], shared factors model a deterministic correlated uncertainty set. The worst slack b + v·z equals b − Σ|vᵢ|. Apply this reduction before elimination to require one witness valid throughout the uncertainty set. Apply it after elimination for a separate witness at each realization. The distinction matters for x ≤ p₁ and x ≥ p₂ along p₁ = p₂ = z. Every realization has a solution, yet no fixed x works. Independent intervals even destroy the first property. See `Aggregation.worst`, `Regions.robustIff` and `robust`. The method covers these transformations and additive latent shifts. General nonconvex aggregation, zero-denominator conventions and empirical covariance estimation remain outside scope.

## Evidence and prior work

- [Gleeson and Ryan](https://www.math.ucdavis.edu/~deloera/MISC/LA-BIBLIO/trunk/RyanJennifer2.pdf) connect minimal infeasibility to alternative vertices. [MARCO](https://markliffiton.com/publications/cpaior13_liffiton_MARCO.pdf) exploits monotonicity in enumerating infeasibility. Related membership-query results include [bounded-degree hypergraph learning](https://theory.stanford.edu/~nmishra/Papers/generatingAllMaximalIndependentSetsBoundedDegreeHypergraphs.pdf). The repeated-group example has growing degree.
- [Cslib Frontier](https://www.cslib.io/cslib-frontier/CslibFrontier/Foundations/LinearAlgebra/Matrix/FourierMotzkin.html) documents formal elimination. See also the [earlier literature review](Projection.md#scope-and-prior-work) for labelled inference. Classical facet minimality is relevant at a fixed support. The argument here requires preservation across all activations.
- [Boyd and Vandenberghe](https://www.stanford.edu/~boyd/cvxbook/bv_cvxbook.pdf) cover linear-fractional programming. [Ben-Tal and Nemirovski](https://www2.isye.gatech.edu/~nemirovs/robmp.pdf) develop robust optimization. No priority claim is made for those reductions or the elementary counting method.

The specific research candidates are the support-by-support minimum certificate and the single-answer perturbation within shared-weight systems. This review establishes no priority claim. All archived results are retrospective. See [the benchmark](../research/uncertainty/regions.md) for limitations.
