# The exact number of subset queries for a smallest conflict

A query asks whether a subset of a labelled n-element set passes. Passing is downward closed. Every failing set contains a failing subset of size at most r+1. A deterministic tree must return a smallest failing subset, including the empty set when appropriate, or report that the full set passes. Ties are allowed. The oracle is unknown and supplies one bit per query. Depth counts repetitions. Local computation is free.

For **n ≥ 2 and r ≥ 1**, set d = min(r, ⌊n/2⌋) and W = C(n,d). The least possible worst-case depth is

    Q(n,r) = W + 1.

[Exact.lean](Exact.lean) proves this as an equivalence for every depth budget k in Width.minimax. It includes ranks at least n. For 1 ≤ r < n, Width.threshold proves that C(n,r)+1 is optimal exactly when n ≥ 2r−1. For fixed r the first admissible size from which this holds is max(r+1, 2r−1). In particular (4,3) costs seven, whereas (5,3) costs eleven. The prior eventual bound and the implementation-specific conditions in [Minimum.md](Minimum.md) remain sufficient. The new proof makes no efficiency claim for constructing the tree.

Rank zero is different. With three labels, the always-passing world, empty failure and three distinct isolated singleton failures force five distinct answers. Two queries cannot suffice, contradicting W+1 in that regime. A singleton panel with unrestricted empty failure also needs two queries. The empty panel needs one.

## The forced path

Take a baseline passing exactly the sets of size at most d. For each d-set change its answer alone to failure. All these systems satisfy the promise. As the minimum size changes, the baseline path must query every d-set. The all-passing oracle agrees on all of them and needs a different answer. This forces another query. Width.hardLower applies the argument to the normalized polynomial oracles of [Minimum.lean](Minimum.lean). Width.sandwich transfers the equality to every intermediate class containing these oracles and satisfying the promise.

## A descent that pays for itself

In [Width.lean](Width.lean) call a set live if it fails in at least one world consistent with the answers so far. Live sets are upward closed inside the panel. Write L(j) for their number on layer j. Counting adjacent incidences gives

    (n−j+1) L(j−1) ≤ j L(j).

When 2j ≤ n and L(j)>0, descent saves at least one query. When 2j=n+1 the same saving holds if even one j-set has passed. To see the strict inequality, move a live j-set closest to that passing set one exchange closer. The exchanged set cannot be live. Their common predecessor cannot be live either. This loses an incidence on the right.

With a failing incumbent of size at most j+1, query any live j-set. A pass removes at least one possibility on that layer. A failure supplies a new incumbent and pays for the entire next layer by the strict inequality. An empty live layer implies every smaller set passes by extension. The proof includes j=0 and does not assume uniqueness.

## From the middle upward

Let h=⌈n/2⌉. For even n start at h+1. For odd n first test h, then h+1 on a pass. An early failure enters descent. In the odd second-failure branch the missing h-set both saves one query and supplies strictness.

After a passing (h+1)-set P, consider sets of size at least h outside its down-set. At each level j ≥ h match each (j+1)-set to a distinct j-subset still outside. There are at least j choices by retaining a label outside P. Each possible image has at most n−j ≤ j parents. Double counting establishes Hall's condition. Composing matchings partitions these sets into W−(h+1) chains.

Query a largest live set up to the current size cap, initially n. A pass clears its entire remaining chain. A failure lowers the cap by one, keeping a sufficient incumbent. At cap h a failure leaves at most as many live (h−1)-sets as remaining chains, by the weak incidence bound. The total including initial probes is at most

    (1 if even, 2 if odd) + W−(h+1) + (n+1−h) = W+1.

## Below the middle

For r ≥ 2 and 2r ≤ n, [Low.lean](Low.lean) fixes an r-set B and probes B plus each outside label. After p positive answers at least pr distinct r-sets pass, plus B when p>0. A failure enters descent within budget. If all m=n−r probes pass, query the full set. On failure maintain a failing pool and a mandatory subset of it. Test deletion of one undecided label. A passing deletion makes that label mandatory, a failing deletion shrinks the pool. Stop at pool size r+1 or mandatory size r+1. The promise implies failure of the mandatory set in the latter case. This takes at most n−1 deletions, since a gap of one cannot leave both stopping conditions false. Finish by descent at r. The budget is m+n+W−mr−1 ≤ W+1 because (r−2)(m−1) ≥ 0.

## Rank one

[Pairs.lean](Pairs.lean) uses the earlier block theorem from n=20 onward with L=⌊n/4⌋ and 2L disjoint pairs. Sizes two and three follow from the middle-layer argument. For sizes four through nineteen, first test disjoint pairs. A failure pays for checking the remaining possible singletons and the empty set. When all pairs pass and n is odd, query the last five labels (three at n=5). On failure check the lone singleton. If it passes, a failing pair lies in the suffix and all singletons globally pass.

The remaining subproblem has passing blocks, and every singleton passes. Search for the first failing prefix, retaining an extra outcome for feasibility when needed. If the first failure occurs upon appending a vertex, some failing pair joins it to a vertex strictly before its block. Binary search for such a partner. The Plan constructors check ordered splits and reserve the required partner depth at each leaf. At n=8 query the first six after the four pairs. On failure search inside those six. On success put the last pair first and the six passing labels last. Both branches fit four further queries. This change of ordering matters for that restricted prefix strategy.

## Verification

Run `bash formal/check.sh` with the pinned toolchain and `python -m pytest tests/test_width.py`. The latter enumerates Boolean truth tables directly through n=4, solves the game by minimax with all tied outputs, and independently optimizes the finite prefix-tree lengths. The Lean proofs quantify over arbitrary panels. Classical choice enters the existence proof. No source-to-executable correspondence or independent external replication is asserted.

## Exactly which affine systems?

[Affine.lean](Affine.lean) treats one real affine equality per label, with coefficients hidden from the algorithm. Use homogeneous coordinates in a space of dimension D+1 and a nonzero normalizing functional b. The parameter space is b(x)=1. Each label adds fᵢ(x)=0. Ordinary equations aᵢ·y=cᵢ take this form by writing x=(1,y) and fᵢ(x)=aᵢ·y−cᵢ. Conversely a basis of ker b and any origin on the slice give the ordinary coordinates. The Lean carrier uses coefficients of polynomials of degree at most D, linearly equivalent to D+1 real coordinates.

Affine.family gives a representation criterion. For each oracle choose a single nonzero target b and a vector fᵢ per label in the dual space. For **every** subset, failure must be equivalent to membership of b in the span of its vectors. The forward implication uses linearity. In the reverse direction the double annihilator identity gives a common zero where b is nonzero, and scaling normalizes it. The vectors must work simultaneously for all queries to that oracle. Different oracles are allowed different coefficients. This is the real representable matroid port condition. It excludes empty failure. It does not characterize arbitrary intersections of halfspaces or several equations per label.

Affine.rankBound extracts a basis from the selected rows, bounding minimal failures by D+1. Affine.obstruction shows that a minimum failure of size d+1 forces D ≥ d. The polynomial lower-bound family attains this minimum at d=min(r,⌊n/2⌋) using the slice p(0)−c·coeff_d(p)=1 and evaluation at distinct negative primes. Larger ambient spaces project onto this model by truncation. Zero report rows realize the all-passing alternative. Thus even the class consisting of **all** affine equality oracles in dimension D has exact depth C(n,min(D,⌊n/2⌋))+1 for D ≥ 1 and n ≥ 2 (Affine.affineExact). This says nothing about algorithms given the coefficient matrix directly.

## Originality assessment

The underlying search tasks differ in what must be returned.

- [Lovász and Recski, Theorem 9 (1982), p. 176](https://dml.cz/bitstream/handle/10338.dmlcz/701272/WSAA_10-1982-1_18.pdf) explicitly force every middle-layer query on 2d elements by deleting a single basis. [Jensen and Korte, Complexity of Matroid Property Algorithms](https://doi.org/10.1137/0211014) study independence-oracle obstructions. [Huang, Luo and Li, Theorem 3](https://arxiv.org/pdf/2111.12900) use a uniform matroid with a single basis removed for girth. This is the single-answer change in the forced path. The feasible alternative contributes the extra query.
- [Angluin and Chen](https://www.jmlr.org/papers/v7/angluin06a.html) use the same test with the answer reversed for learning a hidden hypergraph. Full reconstruction asks for more information. [Minimal sets over monotone predicates](https://arxiv.org/abs/1402.3011) allow an inclusion-minimal output. Such an output need not be shortest.
- Hall matching, the incidence inequality, binary search, rank-nullity and the span criterion are classical. The candidate contribution is the matching **finite** depth for a minimum-cardinality witness, including ties and the feasible alternative, under the rank promise. The argument combines a strict incidence saving at the tied middle levels with matching after a passing probe, a separate low-rank strategy, and small rank-one certificates. The same sharp cost survives the restriction to one affine equation per label.

The search covered monotone-function identification, shortest circuits and matroid oracle bounds, hidden hypergraph searches, minimal sets and conflict extraction. It did not establish publication priority.

[Executable search, restricted queries and randomized complexity](Randomized.md)
