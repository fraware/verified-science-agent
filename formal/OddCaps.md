# Odd middle layers under a query cap

## Model and claims

Let n = 2d+1, h = d+1, r ≥ h and W = C(n,d). Passing sets form a down-set. Every failure contains a failure of size at most r+1. The output is any failure of minimum cardinality, or feasibility if the ground set passes. Randomization is a finite mixture, chosen before seeing the input. All probabilities below are worst-input success probabilities.

The positive-cap upper bound on success is k/(W+1), from the two-reference argument in [Third](Third.lean). The leaf-count bound is 2^k/N, where N = 1 + ∑_{i=0}^{min(n,r+1)} C(n,i). Distinguish the following levels of evidence.

* [Cross](Cross.lean), [Many](Many.lean) and [Retain](Retain.lean) address the general high-cap construction and the expected-cost extension.
* [Quartet](Quartet.lean) covers the four-answer tree, its execution and the implication from balanced marginals. The combinatorial scheduling and uniform relabeling below are paper arguments.
* The finite certificates and the exceptional expected-cost tree are independently replayable exact computations. They have no Lean reflection theorem. The solver that proposed the certificate is outside the verification boundary.

## High caps

Write m = W+1−k. For d ≥ 2 and 0 ≤ m ≤ d−1 the upper bound k/(W+1) is attained.

A live panel fails in at least one world consistent with the transcript. Let D and F be the live d- and h-panels. When D is nonempty and F is proper,

    |F| ≥ |D| + d.

Indeed, D cross-intersects the complements of all missing h-panels. The [Hilton–Milner cross-sum inequality, Theorem 1.3](https://arxiv.org/pdf/2009.09396) gives |D| + W−|F| ≤ W−C(d+1,d)+1. One live d-panel and its h-supersets give equality. This is the best uniform additive reserve, including cases with many missing panels. It does not specify the entire profile at each prescribed number of missing panels. Our proof uses uncrossing. Choose a maximum-sum pair minimizing the smaller family. A transposition fixing one smaller-family member forces that whole family to be invariant, since intersecting on one side and taking a union on the other preserves the sum across the two new pairs. The larger families must overlap by the common member's disjoint-neighbor count. A closest pair and a transposition decreasing their intersection then force a singleton in any putative counterexample.

Omitting m panels leaves enough budget to scan the rest. After the first observed failure the live lower layer costs at most the number of unqueried live panels minus one, by the reserve at that transcript. If no failure occurs the lower layer is empty of live panels. The analogous lower scan uses the ordinary surplus lemma one level below.

Fix X of size h and P of size h+1. If P passes, ask a panel Q of size h+2. No nesting is necessary. A failure at Q starts a sweep up through h+1 outside P, with W−(h+1) colors and one unit of additional cost. A passage at Q starts a sweep up through n outside Q with W−C(h+2,h) colors and n−h additional cost. Including the probe of Q, either costs at most W−d. This uses the anchored chain and sweep theorems of [Width](Width.lean).

Ask X first. Select a uniform k-subset of each of two lists of length W+1. Their marginal laws suffice and a bijection of the two sample spaces couples them.

* Failure at X uses the d-layer plus X. Reserve X for the last answer if retained, otherwise reserve any retained d-panel. Scan the rest, descending after an observed failure.
* Passage at X uses the h-layer without X, P, and a special ticket for the upper search. If this ticket is retained, ask P and take the upper search on passage. On failure scan the other retained tickets as above with P for the incumbent. If the special ticket is absent, skip the P probe and use the same scan.

On inputs with a smaller failure, descent suffices. Otherwise fix any failing panel at the scanned level, or use the incumbent or upper ticket as indicated by its truth value if that level is clear. Retaining this one ticket suffices. Each ticket is retained with probability k/(W+1). The argument allows ties and pays for the initial query and every continuation.

## Expected cost

For 1/(2d−1) ≤ p ≤ 1 and d ≥ 2 the value is

    (W+3/2)p − 1/2.

Take m = d−1. Omit m specific d-panels and m specific h-panels distinct from X. The paid tree has depth W+1−m and succeeds whenever none of these 2m panels solves the input. Give it mass a = (1−p)/(2m), give each omitted answer mass a as a zero-cost guess, and give the depth W+1 complete solver mass p−a. The weights sum to one, are nonnegative in the stated interval and cover every input with mass at least p. The cost is (W+1)p−ma. The opposite inequality is [Odd.lower](Odd.lean), which bounds actual expected queries on two individual references.

At n = 5, a separate depth-seven tree omits four panels on each layer. It takes X = 7 and P = 30 as binary masks and probes the full set after P passes. From each failure, scan lower layers in lexicographic combination order, skipping known positives and the eight masks 3, 9, 17, 10, 11, 19, 13, 21. The replay checks every down-set. The same mixture with m = 4 reaches 1/9. At n = 3 see [Three](Three.lean). Thus 1/3 is not a breakpoint of the expected-cost function in any of these odd high-rank games. We do not infer that the new sufficient endpoints are breakpoints.

## A range of exact small caps for arbitrary n

For any n and r put b = 2^k, let N be the output count above, and let M be the largest included binomial layer. If bM ≤ N, optimal success is b/N. This matches the leaf count. For odd high ranks M = W.

Make one contiguous block per rank in increasing order, of length b times its population, including one final block of length b for feasibility. Draw a uniform residue modulo N and visit the b positions with that residue among 0,…,bN−1. Every block has length at most N, hence the selected ranks strictly increase. Independently draw a uniform ordering of labels. For each selected rank take the corresponding prefix, with feasibility represented by the last possible rank. Each rank of population c appears with probability bc/N. Its prefix is uniform by relabeling, giving each answer marginal b/N. Fix a solution before sampling. When included it is the first failing prefix, or is feasibility after all panels pass. Binary search takes exactly k probes. For example n = 51, r = 50 and k = 3 satisfy the inequality.

[ChainCap](ChainCap.lean) treats the ordered-row search and the reduction to inclusion marginals. The residue and permutation arguments are mathematical proofs. The implementation uses O(n) rank and label steps with arbitrary-precision integers. This construction also applies outside the odd regime.

## Two queries

The optimal success is 4/N. For n = 3 see the finite certificates below. For n ≥ 5, take four copies of each output and sort by rank, with feasibility ranked n+1. Make N rows of four distinct outputs. Each row will be uniformly relabeled. It suffices to realize four occurrences per output in aggregate by rank, since each relabeled slot is uniform at its rank.

Normally take the four consecutive blocks of length N as columns. If the first two ranks in a row are a < b, realize them by A strictly inside B. Let C and E denote the last two outputs, with C a panel. Ask B. On failure ask A, returning A on failure and B on passage. On passage of B ask C, returning C on failure and E on passage. If any row member solves the input this succeeds, including ties. In particular if a later member solves and B fails then B already has minimum cardinality.

For d ≥ 4 put L = ∑_{i<d} C(n,i). At d = 4, L = 130 > 126 = W. Increasing d by one gives L' = 4L+W−C(n,d−1), W' < 4W. Hence 4L ≥ N since N ≤ 2L+2W+1. The first column stays below rank d. Each such rank has multiplicity at most 4C(n,d−1) ≤ N since the pool includes both middle layers and both neighboring layers. Thus equal first and second ranks are impossible. There are enough distinct realizations of repeated ranks, since ranks 0, n and n+1 occur only four times each, fewer than the block length.

For d = 2,3 first remove e = N−4L exceptional rows. Each takes two d-panels differing by one label, one rank d+2 panel and the largest remaining rank (remove the largest before the rank d+2 slot). Ask the union of the first pair instead of B. Its size is strictly smaller than both later ranks. On failure exactly the same two-way rule for A and B works whenever the row contains a solution. The remaining sorted multiset has four columns of length 4L. The first consists of ranks below d and all later ranks are at least d. For n = 5, (N,e) is (32,8) or (33,9). For n = 7 these pairs are (121,5), (128,12), (129,13). In each case 2e ≤ 4W, e ≥ 4, and there are at least e copies of rank d+2 and 2e copies of ranks ≥ d+2. The exceptional slots exist and no row takes feasibility twice. The construction is executable in [two_query.py](../research/uncertainty/two_query.py). Materializing it takes space proportional to the pool size.

At the leaf-count bound every positive-weight tree has exactly 2^k distinct labels in the pool and solves every unique-answer input represented by a leaf. To see the universal quantifier, choose one such input per label arbitrarily, fill other slots with the canonical hidden-panel inputs and apply [leafRigidity](Quartet.lean). Ties remain separate obligations.

## Paired ranks and the three-query theorem

For odd n ≥ 7 and r ≥ (n+1)/2 the best success with three probes is 8/N. We give a general schedule and eight finite orbit certificates. Multiple correct answers matter for those certificates.

### Paired schedule

Let b = 2^k ≥ 4. For each rank let c be its population and A the number of earlier outputs. Assume

    2b < N,     bc ≤ 2N,     b(c−A) ≤ N

at every rank. Then b/N is attainable. Make consecutive rank intervals of length bc/N on [0,b). Choose U uniformly from the 2N grid points i/(2N), 0 ≤ i < 2N. Take a singleton position U, two slots at each position 1+2U, 3+2U,…, b−3+2U, and one final position b−1+U. The expected number of slots in each interval equals its length. Indeed, each two-unit region has N grid points per unit each counted twice, and the two singleton regions have 2N grid points per unit. Every rank boundary is a multiple of 1/N.

The first two positions are in different ranks. If U ≥ bA/N then 1+2U ≥ b(A+c)/N by the third inequality. Subsequent paired positions are two apart, and no interval is longer than two. Only the last singleton might repeat the preceding pair's rank. The paired ranks exclude zero and the last two singleton populations (full set, if included, and feasibility), since 2b < N. A repeated last rank is at least two since the first two rank intervals together have length at most b/N + 2 < 3.

Draw a uniform permutation. A pair of rank j consists of the prefix of length j and the prefix with the last label replaced by the next one. Use the prefix for each singleton, except for feasibility and a repeated last rank. For the latter replace the penultimate label instead of the last. Each slot is uniform at its rank and output labels are distinct, giving marginal b/N. The binary-search pivot is the last position of the left half. In every block longer than two this is an even one-based index, hence a prefix containing all earlier panels in that block. In a block of length two it contains the only left candidate. If the pivot passes, a solution in the block must lie on the right. If it fails and a solution lies on the right, the pivot is itself a solution. Ties cause no loss. The recursive property and its use are formalized in [ChainCap](ChainCap.lean).

To specialize to b = 8, the largest value of c−A in the full n=11 binomial row is 98. Each difference at the next n is the sum of two preceding differences by Pascal's identity, extending by zero on the left and by the negative total on the right. Thus c−A ≤ 2^(n−4) ≤ N/8 for n ≥ 11. Truncating the row and appending feasibility preserves this inequality. For odd n ≥ 13 write L = ∑_{i<d} C(n,i), V = C(n,d−1). At n=13 we have L+V ≥ 2W. Increasing n by two gives L' ≥ 4L, W' < 4W, and V'/W' ≥ V/W. Thus N ≥ L+2W+V ≥ 4W. At n=11, r ≥ 7 the count also reaches 4W. This leaves n=7,9 and (11,6).

### Exceptional three-query rows

Run [eight_check.py](../research/uncertainty/eight_check.py) on [eight_rows.json](../research/uncertainty/eight_rows.json). Each record consists of depth-three trees with rational masses summing to N/8. Normalize by this sum, then uniformly permute the labels. For each rank j the total weighted number of occurrences is c, the population of that rank. For feasibility or a unique solution the transcript check guarantees success when its label occurs. At a putative minimum x, queries smaller than x pass and supersets fail. All other larger queries get both replies. For a unique solution all other equal-size queries pass.

For m = 2 or 3 tied solutions, consider one leaf x of rank j and one chosen target. Condition on the relabeling sending x to this target. Each other rank-j panel y among the queries and labels is uniform over C(j,i)C(n−j,j−i) images, where i is its intersection size with x. The checker sums the reciprocal counts over distinct y and verifies a bound of 1/3. With conditional probability at least 1−(m−1)/3 none of these panels is another solution. The unique-solution transcript check then applies. These clean events are disjoint across slots and chosen targets. The success mass relative to a unique solution is at least m(1−(m−1)/3) ≥ 1.

For m ≥ 4 the checker counts a row at most once per rank when some slot guarantees success even allowing arbitrary equal-rank replies elsewhere. It remembers any other failing panel of the same size as an acceptable answer. Such rows have total mass at least c/4. Fix a protected slot in each. It maps to a solution with probability m/c, giving mass at least one before normalization. This proves the claimed probability for every input without enumerating the seven-, nine- or eleven-label oracle spaces. The tie argument has not been mechanized in Lean.

## Exact finite reconstruction

| k | n = 3, r ≥ 2 | n = 5, r = 3 | n = 5, r ≥ 4 |
|---|---|---|---|
| 0 | 1/9 | 1/32 | 1/33 |
| 1 | 2/9 | 1/16 | 2/33 |
| 2 | 4/9 | 1/8 | 4/33 |
| 3 | 3/4 | 13/53 | 13/54 |
| 4 | 1 | 6/17 | 8/23 |
| 5 | 1 | 40/89 | 4/9 |
| 6 | 1 | 6/11 | 20/37 |
| 7–11 | 1 | k/11 | k/11 |

The minimum budget for a specified p is the first row reaching p. At larger caps success is one. At five labels rank three excludes exactly the ideal passing all proper subsets but failing the full set.

Run from the root with Python 3.10+ and assertions enabled.

    python research/uncertainty/fixed_replay.py
    python research/uncertainty/eight_check.py
    python research/uncertainty/seven_check.py
    python research/uncertainty/reference_prices.py
    bash formal/check.sh

The first three commands need only the standard library. The fourth uses SciPy for optional reference discovery. It prices a family consisting of one removed j-panel in the ideal passing through j, plus pure thresholds and feasibility. It separates violated deterministic trees in an LP over orbit weights. Its rational checks establish optimality within that restricted family. On the full game, tree proposals came from optimizing over intervals of ideals modulo permutations, with hand-designed ticket scans for the largest caps. The delivered objects are explicit rational mixtures. The independent replay needs neither optimization algorithm.

Each JSON tree is a leaf mask, null for feasibility, or [query, pass subtree, fail subtree]. The leading integers per seed give its probability numerator and denominator. Draw a seed then conjugate by a uniform permutation. The verifier checks the entire syntactic depth and evaluates every ideal. It sums integer ticket counts over each permutation orbit, which equals symmetrization by orbit-stabilizer. For the reverse direction it reconstructs the scored truth tables from weights and independently maximizes successful weight on every residual state by trying all queries and all legal outputs, including tied minima. The first n+1 weights price individual defects by size, the next n+1 price the thresholds through 0,…,n. This checks both inequalities without trusting solver tolerances. The finite sampler assumes unbiased integer draws. Randomness quality is outside the proof.

### Seven labels

[Seven](Seven.md) now gives matching full-game strategies and four sharper rank-four obstructions. It also derives the first departure from the expected-cost line.

[seven_check.py](../research/uncertainty/seven_check.py) reprices 96 integer witnesses for ranks 4, 5 and 6 and depths 3 through 34. Rank 6 represents all larger ranks as well. This second calculation restricts to the positive support and uses sets of surviving threshold indices. For example, at rank 6 the success caps at depths 4, 5 and 6 are 30/301, 120/923 and 10/63. All three are strictly below both the leaf and two-reference bounds. These are upper bounds for the full input class. A matching strategy on the restricted game is insufficient for full-game equality. The discovery routine rejects numerical proposals unless it recovers a matching rational solution for the restricted game.

## Which deterministic trees appear?

For a given finite payoff matrix a and known value p, a candidate column t appears in some optimum exactly when the deficit vector p−a(t) belongs to the downward closure of the cone generated by a(i)−p for i ≠ t. Divide the other probabilities by the positive mass of t. Conversely, assign t unit mass, add the nonnegative compensating coefficients and normalize. [FaceSupport](FaceSupport.lean) gives this feasibility criterion. It is not a cheap enumeration of all trees.

There is more structure at the two-reference bound. Let the depth cap K be at least two. Every positive-weight tree must score 2K on the reference tests. A root outside the h-layer sends at most one test away from the common reference path. That branch scores at most one and the other at most 2(K−1), a contradiction. At an h-root each branch has a single reference and scores at most K. Both must attain K and spend all K−1 remaining queries on their respective references. See [RootSplit](RootSplit.lean) and [Tight](Tight.lean).

For the finite certificates, fix a root size and maximize scored weight on each of its two residual states. A strict loss excludes the entire orbit of such roots. For each surviving size the stored mixture or an additional balanced quartet schedule exhibits positive mass. These checks yield all possible root sizes in optimal mixtures.

| Labels | Budget | Possible root sizes |
|---|---|---|
| 3 | 2 | 1, 2 |
| 3 | 3 | 2 |
| 5 | 2 | 1, 2, 3, 4 |
| 5 | 3 | 2, 3 |
| 5 | 4–9 | 3 |

The implementation [odd_tickets.py](../research/uncertainty/odd_tickets.py) samples the high-cap construction and uses a descending scan, excluding subsets of known passing panels. It materializes the two ticket lists. Its operational tests are separate from the existential Lean argument. For the finite trees use draw and play in the replay module with the trees field of the chosen JSON record. The integer program and LP used in discovery are unnecessary for execution.

## Priority and limitations

The cross-sum theorem is classical. [Sudakov, Tomon and Wagner](https://arxiv.org/abs/1911.09533) study almost uniform decompositions of the Boolean lattice into chains. The sampling argument here only needs fractional output coverage. The relevant comparison is its use after every adaptive transcript, together with the extra probe and retained tickets. [Huang, Luo and Li](https://arxiv.org/abs/2111.12900) study quantum query bounds for matroid properties including girth. Their model and objectives differ from exact finite-seed success on hereditary systems. The literature comparison and alternative computations are internal. No specialist adjudication or independent external replication has taken place. General intermediate budgets beyond the established intervals, an explicit enumeration of optimal supports away from saturated bounds, and an end-to-end Lean proof of the finite certificate interpreter remain open.
