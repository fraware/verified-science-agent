# The cost of finding one smallest conflict

A query asks whether a subset of n labelled reports admits one shared solution. It returns one bit. Assume downward closure and that every inclusion-minimal failure has size at most r+1. Closed affine bands in effective dimension r have this property by Helly, including grouped constraints and a fixed convex domain. The algorithms use a promised upper bound r. The lower bound uses instances realizable in dimension r. No coefficient inspection, solution, dual, IIS or violation score is supplied.

## Exact deterministic complexity for sufficiently large n (P0.2.10)

For fixed r ≥ 1 and all sufficiently large n, the exact worst-case number of queries to return one minimum-cardinality conflict or certify feasibility is

**C(n,r) + 1.**

The same number holds for returning just the size or a feasible verdict. It differs from [recovering every conflict](Regions.md), of order n^(r+1). The threshold question “is any subset of size at most r infeasible?” alone costs exactly C(n,r) for n > r. With a promise that the full panel fails, omit the extra lower-bound query. We make no exact finite search claim outside the conditions below.

### Lower bound by changing one answer

Index reports by distinct positive primes qᵢ. Take real polynomials of degree at most r subject to

    p(0) − c [X^r]p = 1.

The constant coefficient is determined by the other r. Report i imposes p(−qᵢ)=0, one affine equation. For t a set of reports write Q(t) for the product of their primes. The feasible subsets are precisely

    |s| ≤ r and (|s| = r implies Q(s) ≠ c).

More than r roots force the zero polynomial. At r roots the polynomial is a multiple of the monic product of (X+qᵢ), and normalization is possible precisely when the displayed exception does not occur. Below r roots divide that product by its nonzero constant coefficient. This also handles the empty set.

For c=0 the minimum is r+1. Taking c=Q(t) for any r-set t changes only the answer at t by uniqueness of prime products. An adaptive deterministic algorithm must ask every r-set on the baseline path. It must also obtain a negative answer to distinguish the system accepting every subset. That answer needs another query. Counting distinct queries already suffices. For threshold alone query the whole r-layer. Any smaller set extends to it.

For a finite instance these examples also fit into shared nonnegative dataset weights. Choose one witness for each feasible subset, enclose their finite union in a full-dimensional simplex, and use barycentric coordinates. Each report becomes an equality on a weighted average. A positive band width is possible too. On this compact simplex each infeasible subset has strictly positive minimum maximum absolute residual. Use a uniform width below the smallest such residual across all systems. This embedding is a mathematical argument outside the polynomial formalization. It does not impose a common preassigned rounding scale or coefficient bound.

### Matching algorithm

Let h=floor(n/(r+1)), L=ceil(log₂ n), K=C(n,r). The following sufficient conditions are directly testable in [search.py](../research/uncertainty/search.py).

    h r ≥ (r+1)(1+L) + 1
    h + C(n−1,r−1) + Σ_{k=0}^{r−1} C(n,k) ≤ K+1

1. Test h disjoint blocks of size r+1 until the first failure. Retain that block as a candidate. Each passing block certifies r+1 distinct r-sets, marked for skipping.
2. Visit remaining r-sets in lexicographic order. If the first failure contains the first label, scan all smaller layers from size zero upwards and return the first failure, defaulting to this r-set. This branch costs at most the second left-hand side above.
3. If the first failure omits the first label, every r-set containing that label passed or was certified. Every smaller set extends to one containing it. Return this failure.
4. If the entire r-layer passes, return the retained failing block when available. With p passing blocks followed by a failure the cost through this step is at most p+1+K−p(r+1) ≤ K+1. This bound also covers step 3.
5. If every block passed, test the full panel. If it fails, isolate a minimal failure. It necessarily has size r+1. Maintain mandatory B and ordered pool U with B∪U failing. While B passes, binary-search the shortest failing prefix appended to B. Move the last element into B and keep only its predecessors in U. Removing that last element now restores feasibility, and remains sufficient under any subsequent shrinking. Thus termination yields an inclusion-minimal failure. At most r+1 moves cost at most (r+1)(1+L)+1 queries including the final B test. Together with the full query this fits K+1 by the first condition.

For r=1 the second condition grows as n/2+2. For fixed r≥2 it grows as O(n^(r−1)). The first condition also holds eventually. For r=0 one hidden failing singleton or no failure already gives a logarithmic lower bound, and binary search suffices up to constant overhead. Permanent infeasibility is represented by the empty conflict. Query counts exclude the cost of each feasibility decision. The exhaustive fallback and marked layer need substantial resources as r grows.

### Verified adaptive upper and lower bounds

[The exact finite theorem](Width.md) settles the minimax cost for every positive rank and n ≥ 2. The following earlier construction supplies a subroutine for rank one.

[Adaptive.lean](Adaptive.lean) imports the polynomial construction from [Minimum.lean](Minimum.lean). The decision tree returns an actual subset or a feasible verdict. A query must lie in the original panel. Its cost is worst-case depth, charging repeated queries each time. The predicate Valid quantifies over all downward-closed feasibility oracles with the rank promise. The polynomial lower-bound examples satisfy this exact promise.

The formal strategy permits any m disjoint blocks with m(r+1) ≤ n and any integer L with n ≤ 2^L. Its sufficient conditions are

    m r ≥ (r+1)L
    m + C(n−1,r−1) + Σ_{j<r} C(n,j) ≤ C(n,r)+1.

The tree uses the same block savings and star cover as the Python schedule. It improves the extraction budget. Once every r-set passes, every subset of size at most r passes. There is no need to test the mandatory set again. Between a feasible lower panel and a failing upper panel, pivot halves their difference until one pivotal report remains. After shrinking the upper panel to that pivotal boundary, any failing subset must still contain the pivot. Previous mandatory labels are preserved. After r+1 additions the rank promise forces the mandatory set itself to fail. The proof charges at most (r+1)L pivot queries, plus one full-panel query. The earlier, stronger sufficient conditions still apply to the Python implementation.

Theorem sharp is an equivalence for every budget under these finite conditions. Its lower direction bounds distinct queries along a single path by tree depth. Its upper direction constructs the tree by induction. Theorem eventual discharges the size conditions uniformly for n ≥ 16(r+1)² by taking L=floor(n/(2(r+1))) and m=2L. This is a conservative threshold. For example, n=48 and r=3 satisfy sharp with L=6 and m=12, giving 17,297 queries. Neither theorem asserts that the finite conditions are necessary. The proof is about existence of a deterministic tree. It does not emit a runtime-efficient tree or certify the Python source.

## Sparse recovery (P0.2.13)

Let m count minimal failures, D maximal successes, k the maximum conflict size (zero for no failures). Maintain the minimal transversals of the known conflicts. Start with the empty transversal. On adding an edge, extend each disjoint transversal by one member of the new edge and retain the inclusion-minimal results along with the already hitting ones, minimizing the union. Every new minimal transversal contains an old minimal one, proving completeness of this update.

Query complements, skipping previously successful panels. A passing complement is already maximal for the true system since every strict superset contains a known conflict. A failed complement yields a fresh edge by isolation. When all complements pass, every panel avoiding the known edges is covered. For n≥1 this gives at most

    D + m [2 + k (1 + ceil(log₂ n))]

queries. The product of edge sizes bounds D by choosing one label per edge, with the empty product equal to one. Disjoint edges attain that product. Materializing intermediate transversals and testing containment need not be output-polynomial. This is a query bound for two outputs, with no delay guarantee.

For closed convex constraints in dimension r also D ≤ Σ_{i=0}^r C(n,i), interpreting out-of-range coefficients as zero. For each maximal feasible panel minimize squared Euclidean norm over its intersection with the closed domain. Coercivity gives existence and strict convexity gives uniqueness. Add the open strict sublevel set at that optimum. Helly yields an empty subfamily with at most r reports besides the sublevel set, which must be present. Include the fixed domain for free. Those reports determine the identical unique minimizer. Two maximal panels with the same basis share a point and hence coincide. For r≥1, r coordinate groups each offering approximately n/r distinct levels by equality constraints give order n^r maximal panels. The Lean proof checks maximality, coverage and the injection given basis existence and uniqueness. It does not mechanize the analytic existence argument.

### Recovering only the conflicts

With promised rank k, let V be the union of discovered edges. Test each trace T⊆V of size at most k containing no known edge, together with all labels outside V. A pass at T remains valid as V grows. A failure yields a fresh edge by isolation. Restart after updating V. At termination a missing minimal edge e would have been contained in the passing query for T=e∩V, a contradiction checked in traceCover. Since the final V has at most mk elements, total calls are bounded by

    Σ_{j=0}^k C(min(n,mk),j) + m [2+k(1+ceil(log₂ n))].

This avoids enumerating the dual frontier. For 20 disjoint pairs on 1,024 labels the dual has 1,048,576 members while this bound gives 1,301 queries. For fixed positive m,k the leading mk log₂ n term is sharp: the number of systems of m disjoint k-edges is n! / ((n−mk)! (k!)^m m!), each requiring a distinct binary transcript. This counting argument concerns general rank-bounded oracles. It does not assume a fixed affine dimension.

## Signed uncertainty and relative dimension (P0.2.11)

The model is finite conjunctions of closed affine halfspaces on a fixed polyhedral domain. A rule applies when its support is included in the query. Synthesizing arbitrary affine rows is allowed. Cost counts inequalities only. Equalities cost two when written as opposite rows. There is no charge for the fixed domain. For each support H write B for the fixed domain intersected with all constraints of strict subsets and G for the result after adding H's own rows. Both sets are semantic invariants of any equivalent representation: B is the intersection of proper-subpanel verdict regions, with the fixed domain used for the empty support. No support absent from the source can contribute a necessary new restriction.

If B=G, cost is zero. If G is empty and B nonempty, cost is one constant false row. Otherwise let F be the smallest face of B containing G, with dimensions k=dim B, f=dim F and g=dim G. Let m count the relative facets of G whose supporting halfspaces in aff G are not inherited from B restricted to aff G. The exact local cost is

    m + (0 if g = k else f − g + 1).

Sum over supports. This handles signed slopes, coupled polyhedral budgets, unbounded domains and lower-dimensional feasible sets. It says nothing about storage bits, nonlinear predicates or extension variables.

**Construction.** Use slacks ≥0. At a relative interior point of G exactly the rows identically zero on G are tight. Indeed a nonconstant affine slack vanishing there would change sign locally in aff G. Conversely, in the affine space defined by the tight equations the other finitely many inequalities are strict in a neighborhood. Thus those equations define aff G. The tight B rows alone define aff F by the same argument. Their zero face contains G and the point is in its relative interior, proving minimality of that face.

Select f−g independent new tight slacks modulo the tight B equations. Linear independence on augmented coefficient vectors works because all equations have a common zero. Keep these new inequalities. When g<k also impose the negative sum of selected and tight B slacks ≥0. Every summand is nonnegative, forcing all to vanish. Within aff G remove redundant nonimplicit rows one at a time. Each survivor cuts out a facet: join a relative interior point to a witness violating only this row. At the crossing every other nonimplicit row is strict. Two survivors cannot define the same relative supporting halfspace. A facet already supported by B needs no new row.

**Necessity.** Any alternative description uses at least one nonimplicit row per new relative facet. At a relative interior point of that facet some nonimplicit row must vanish, since otherwise the relative boundary would be interior. Its hyperplane contains the facet by the relative interior argument. Distinct facets force distinct rows. Separately, at a relative interior point of G, restrict active new rows to a linear complement of the direction space of G inside that of F. Its dimension is d=f−g. Every sufficiently small step in F respects B and the inactive rows. Thus the active homogeneous inequalities must exclude every nonzero direction in this complement. For d>0 at least d+1 are necessary: the evaluation map is injective, and if square, is surjective and attains a strictly feasible nonzero vector. When d=0 and g<k at least one active new test is still necessary, by moving a short distance toward a point of B outside aff G. The active rows are implicit and distinct from the facet rows. These arguments prove the formula.

[signed.py](../research/uncertainty/signed.py) implements the construction for rational data and rechecks both directions of implication at each target support. The same elimination engine checks those implications. This is a consistency check with shared implementation risk. A strict slack is tested by homogenizing all rows, imposing scale ≥1 and strict slack ≥1. Division by scale and positive rescaling give the two implications. Exceeding the projection budget raises an exception. Four signed coordinate bounds pinning a point in the plane reduce to three synthesized inequalities. If the two lower bounds are inherited, a single additional inequality suffices. [Divergence.lean](Divergence.lean) checks the sum enforcer and positive-spanning lower bound. [Faces.lean](Faces.lean) proves the relative-face formula over finite systems of real linear functionals in a finite-dimensional real vector space. The executable Python rank selection and elimination code remain outside the proof.

### From arbitrary rows to an optimal description

- chooseCenter finds a point of the target at which only universally tight rows vanish. It uses finite averaging. Translating this point to zero permits arbitrary signed intercepts in the original data. Every equivalent competitor contains that point too.
- isFace and leastFace identify the inherited face inside B. faceSpan and targetSpan recover its direction space and the target direction space. dimensionDrop identifies the proper case. gapRank computes f−g as the dimension of a quotient.
- facetEquiv gives a bijection from an irredundant relative description to maximal nonempty proper faces without an inherited supporting row. The proof produces a point on each selected boundary strict for all other relative constraints, and shows that every proper face lies on some boundary. An independent counting argument forces distinct inactive competitor rows from these points.
- activeLower excludes every nonzero quotient direction via the active competitors and proves the additional lower bound. packIff and synthesize construct the matching description using extended quotient coordinates and one reverse sum when needed. minimum combines both directions after translation. empty handles an empty target, including an empty inherited domain.
- localIff proves that preserving all labelled queries is equivalent to preserving each local extension against the original inherited domain. sumMinimum combines the local constructions and lower bounds on a finite well-founded support order. The order of all subsets of a finite label set is the intended instance.

The cost counts rules with arbitrary real coefficients in the original space. The construction is an existence proof. No claim concerns the bit size of a rational minimizer or the minimum size of an extended formulation.

## Executable minimum certificate (P0.2.12)

[Projection.lean](Projection.lean) implements a separate, kernel-checked path in VSA.Minimize. Supply typed rational vectors on the first dim coordinates, fixed frame inequalities v·x ≤ −|b|, a finite list of rule identifiers, homogeneous inequalities vᵢ·x ≤0 and their finite supports. For affine inputs substitute (p,t), include −t ≤ −1 in the frame and interpret parameters as p/t. All other fixed affine rows homogenize with right side zero. Include nonnegative axes only when intended. The formal theorem starts at these typed homogeneous inputs.

The function run returns a finite set and a Boolean. Its set preserves every panel and parameter verdict on the frame, even when the flag is false. To delete i, run exact compiled elimination at its own support against every other applicable row and a violation ≥1. Any strict violation scales up to one or more. A surviving witness stays valid under later deletions. The flag checks for each surviving support a point z where all applicable output inequalities have value ≤−1. This is a sufficient certificate. False leaves the global minimum undecided.

When true, take each survivor's private violating x and add a positive multiple of x to z so its own value becomes 1 while every other applicable value remains ≤−1. Rejection there forces a competing rule of exactly that support, since every proper subpanel accepts. For different survivors with equal support the sum of their marked points passes every applicable inequality. A single competing rule rejecting both would reject the sum. This injects survivors into any equivalent finite competitor with addition-closed rejection, including homogenized affine tests. The theorem runCorrect combines executable reduction, the Boolean check and this cardinal lower bound. A concrete three-row execution checks that two remain and the flag passes. The broader signed synthesis routine above is separate.

## Relationship to prior work

- [Angluin and Chen](https://www.jmlr.org/beta/papers/v7/angluin06a.html) study learning hidden hypergraphs with edge-detecting queries. In our notation the answer is the negation of feasibility. [D’yachkov et al.](https://arxiv.org/abs/1607.00507) already give the fixed-sparsity leading asymptotic. The active-label method and leading term are established territory.
- [QuickXplain](https://ocs.aaai.org/Library/AAAI/2004/aaai04-027.php) and [MARCO](https://markliffiton.com/marco/) are relevant to conflict shrinking and enumeration. [Amaldi, Pfetsch and Trotter](https://www.math.ucdavis.edu/~deloera/MISC/LA-BIBLIO/trunk/Trotter/16100045.pdf) study IIS hypergraphs. Returning an inclusion-minimal conflict and minimizing its cardinality have different specifications.
- [Lovász and Recski, Theorem 9](https://dml.cz/bitstream/handle/10338.dmlcz/701272/WSAA_10-1982-1_18.pdf) give the deterministic middle-layer adversary on 2r labels in 1982. [Huang, Luo and Li, Theorem 3](https://arxiv.org/pdf/2111.12900) use a uniform matroid and a matroid with one missing basis in a quantum query lower bound for girth. On an independence oracle this is exactly the abstract single-flip family above for 0<r<n. The classical indistinguishability argument for the r-layer follows directly. We assign no priority to that adversary. The additional feasible outcome accounts for one further bit query on the baseline. The interpolation proof realizes the family as affine feasibility tests. The matching upper bound covers all hereditary systems with bounded minimal failures, including systems without the matroid exchange axiom.
- [Telgen, 1982](https://ris.utwente.nl/ws/portalfiles/portal/132951467/Telgen1982minimal.pdf) studies minimum representations with equations and inequalities. [Boneh et al., 1989, Lemma 2.1 and the dimension-reduction argument](https://ris.utwente.nl/ws/files/6633171/Boneh_10.1007_BF00940849.pdf) already separate relative facets from dimension reduction and obtain the codimension-plus-one bound for nonzero codimension in the ambient space. The four-versus-three example is classical. [Van Tu](https://optimization-online.org/2018/12/6965/) studies deleting constraints in representations of faces. Here competitors can synthesize arbitrary rows and retain all inherited constraints for free. When B is the whole space the formula recovers the classical bound. When B is a quadrant and G its apex, the quotient has dimension zero and one further inequality suffices. This is the distinction between ambient codimension and the relative correction.
- Candidate contributions for independent assessment are the exact adaptive budget including witness recovery, the explicit affine realization, and the inherited-face correction with additive optimality across supports. The targeted search establishes overlap and does not settle publication priority. The arithmetic inequalities behind the KL checker are standard. Its contribution here is a proof connecting rational evaluation and subdivision to a pooled-distribution verdict.

[Experimental controls and nonlinear extension](../research/uncertainty/minimum.md)
