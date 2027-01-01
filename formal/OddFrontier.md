# Odd-dimensional frontiers

Let n=2d+1, W=C(n,d), V=C(n,d−1), U=C(n,d−2). The query accepts
downward. Feasibility and every minimum-cardinality failure count as
success. All success requirements are pointwise in the input. All random
choices below are exact and independent except where explicitly conditioned.

## Expected cost

For d≥2, r≥d+1 and 0≤p≤1 the line (W+3/2)p−1/2 is attainable precisely when

    (2W−2V−1)p ≥ 1.

The universal lower bound is Odd.lower. Necessity follows from
Breakpoint.necessary. For sufficiency, use the insurance theorem in Pruned
with m=V+1. A paid search costs at most V+2 and misses only 2(W−V−1)
specified panels. At the endpoint each omission and the paid search gets
one equal ticket. Above it interpolate with a complete solver. For d=2 use
FiveSeed. The construction below works from d=3.

Retain all layers except d,d+1. Retain V+1 panels in each of these two.
First give every (d−1)-panel a parent, adding label 0 whenever possible,
then fill arbitrarily. Give every retained d-panel a parent, preferring
label 1, and fill again. Every retained panel below the top has a retained
parent. Every d-panel containing 0 and every (d+1)-panel containing 0,1
is retained.

Query the prefixes of lengths d+1 through n up to first failure. All
passes certify feasibility. On failure at t+1 the incumbent has size t+1
and the budget left is V+1−(t−d). If t>d the prefix of length t passed.
It clears at least C(t−1,d−1) retained d-panels and C(t−2,d−1)
retained (d+1)-panels. At other ranks i it clears C(t,i). At t=d use
zero credit. The resulting live counts L satisfy

    L_i + t − i ≤ V+1−(t−d)     for i ≤ t.

This is Stair.Counts. The middle estimates follow from C(b,a)≥2(b−a)+1
for b≥a≥2. The same estimate applies at d−1 and d+2 using symmetry.
All other counts are at most U and V−U≥3d for d≥3.

For top rank j and budget b maintain L_i+j−i≤b on every nonempty
rank i≤j. Lift any lowest live panel through retained parents to rank j.
All parents on this path are live by heredity. A pass removes at least one
panel in each nonempty rank. A failure replaces the incumbent and drops
the entire top rank. Both transitions preserve the inequalities with one
less query. A live panel is impossible at zero budget. If all minima
are retained, no strictly better minimum disappears on either transition.
In fact the insurance argument only needs correctness when all omitted
answers are wrong.

[Frontier](Frontier.lean) equates weighted observable success and cost under
the Boolean tree interpreter to the mathematical predicates, seed by seed
and then under summation. The quantifiers cover all Boolean realizations
agreeing on legal panels. [Stair](Stair.lean) proves the search reduction
and checks the numerical profiles for nine and eleven. [Universal](Universal.lean)
discharges the profile inequalities symbolically. The result uses existential
finite real weights and legal trees. It does not derive entropy or certify
Python translation. [stair.py](../research/uncertainty/stair.py) gives an
executable endpoint search with explicit ticket and no precomputed tree.

## Rational band

For r≥d+2 and U+3≤k≤V+1 the value is

    p = 2k(k−1) / ((2W+1)(k−1)+V+1).

The Lean converse is Band.obstruction. For d=2,3,4 the finite matching
checks are in [Band](Band.md). Here is a construction for every d≥5.
Its depth and tie arguments below are mathematical proofs outside Lean.
The code is [ladder.py](../research/uncertainty/ladder.py).

Use exactly the A,B,C,D rows and masses of Band, including the boundary
adjustment at V+1. Write D0,H,J for the ordinary pools at d,d+1,d+2,
and X,Y for the pivots at d+1,d+2. The row named D has no J.
Retain all ordinary panels and pivots above d+2 in A except for the
specified boundary sacrifice. At those heights pivots are prefixes.
Use the descending search above with an optional free final guess on the
*initial* scan rank. In this case only that rank gets an extra place.
When one live panel remains there, reserve it without probing, drop the
rank and continue below. Every previous pass was a real query. A guess
never clears a subset. A failed discarded pivot need not be recovered.

### Filling the pools

On each layer below d use ceil(p times layer size) panels. Start at the
bottom. Give each selected panel a parent on the next layer and pad to
the target, possible by monotonicity of the binomial coefficients. Continue
these parent choices to d,d+1,d+2, without padding on those three layers.
The resulting cores have at most L=ceil(Vp) panels each. Since p≤k/W
and V/W=d/(d+2), L≤k−2d−5. Indeed k≥C(2d+1,3)+3 implies
2k≥(2d+5)(d+2) for d≥5 by expansion.

In A include a fixed additional collection. In the prefix of size d+3
take three (d+2)-panels, five members of their lower shadow and six
members of the latter shadow. Each shadow is large enough even using
just one parent. For each q=4,…,d add two distinct nested chains
of sizes d,d+1,d+2 within the prefix of size d+q, each containing its
last label. For example omit one of 0,1 from the first d labels, include
the new label, and then add labels d and d+1. The totals at the three
ranks are 2d, 2d−1 and 2d−3. These additions ensure coverage by
parents at every step.

Fill J to its ordinary target before choosing Y uniformly on the entire
layer. Replace Y if present, preserving all other panels. J together
with Y still covers the next lower core. Include three children of Y
in the H core. Fill H inside the shadow of J together with Y. In mode
D the whole layer is available. Draw X independently and uniformly,
replacing it on collision from the same allowed set. Finally include
three children of X and two distinct additional children of the three
chosen children of Y in D0, omitting the latter requirement in mode D.
Fill D0 in the shadow of H together with X.

Here are the slack checks. The core counts including additions are bounded
by L+2d+5, L+2d+2 and L+2d−3. The first bound is needed only in A,
where the target is k−1. For this row use the slightly stronger
L≤k−2d−6, which follows from the same cubic inequality with 2d+6.
J never needs more than V−1 ordinary panels. The shadow of J with Y
has size at least (d+2)(|J|+1)/d by double counting incidences.
Since |J|≥k−3 whenever present, this is at least k+1, allowing even
a replacement. The shadow of H with X has at least |H|+1 members by
equal degrees between the middle ranks. This covers the D0 target.
A pivot in a core is still available as a parent until it passes.
After passage no live panel needs it.

### Depth

At each failure start immediately below the failed pivot. After all
pivots pass in a short row, start at its last pivot rank. Use the
descending invariant from the expected proof. In detail:

* Below d, the bound L≤k−2d−6 covers even d+1 pivots and a descent
  of d levels. In A all passes imply feasibility.
* At the first failure X there are k−1 calls left. The d count is
  k−1 or k with a reserve. In D after X passes, the H count k has
  a reserve and at least three d-panels cleared.
* At failure of Y, k−2 calls remain. H has k−2 ordinary members
  or k−1 with a reserve. At least three d-panels have cleared.
  After Y passes, at least two ordinary H members and at least five
  d-panels have cleared. This suffices for the B,C final J scan
  with k−2 calls and for failure at the third pivot with k−3 calls.
  At the boundary the extra J member in the adjusted A row uses the
  reserve. The B,C terminal default removes their need for a reserve.
* In A after q≥3 passes and failure at the next pivot, k−q−1 calls
  remain. The prefix clears at least 2q, 2q−2 and 2q−4 ordinary
  members at d,d+1,d+2, allowing for the loss of X and Y from the
  fixed collections. These counts give the invariant directly. In the
  adjusted row J is the full layer except Y, hence at least
  C(d+q,d+2)−1≥2q−3 ordinary members clear. At d+3 the live
  count is at most U−C(d+q,d+3)≤U−2(q−3)−1. Higher
  counts are at most C(n,d−3)≤U−2d−1 by the adjacent binomial
  ratio (U−C(n,d−3)=6U/(d+4)).

### Why independent pivots protect ties

Uniformly relabel the completed tree. For a fixed layer of N panels
and any two distinct witnesses, their orbit graph under relabeling is
regular and edge transitive. It is connected here. For two subsets differing
in one element, a common neighbor of prescribed intersection size l with
each can be made from l shared elements and the rest outside the union,
or from l−1 shared elements, both differing elements, and the rest
outside the union. One of these choices fits since n is odd (equivalently,
take complements first to work with subsets of size less than n/2).
Single-element replacements connect the whole layer.

Every proper nonempty vertex set has edge boundary at least the degree.
Indeed take a smallest side of a minimum cut, minimizing cardinality.
Its translates are identical or disjoint by cut submodularity, since
overlapping distinct translates have proper union. They partition the
vertices. Edge transitivity then excludes internal edges, since some edges
cross between blocks. The cut size is at least the degree.

Consequently, a fixed ordinary base of size b, 0<b<N, after random
relabeling covers at least one of two witnesses with probability at least
(b+1)/N. The first is covered with probability b/N and the directed
crossing from the second to the first adds at least 1/N. Conditioning
on the relabeled pivot leaves this calculation unchanged because that
pivot was drawn uniformly after the base. If the pivot is outside the
minima, replacement only removes the pivot. If it is among them, count
the retention mass. At H all rows have nonempty bases, at J the active
mass is z. In each case active mass is at least retention mass, so the
extra 1/N compensates the missing pivot contribution in the ordinary
count. For singleton minima use the final counts under relabeling.
At higher layers A includes every nonpivot and aggregate retention is p,
including the transition default. Below H a fixed witness suffices.
Feasibility has mass p. This proves matching without an independence
assumption between the completed ordinary pool and its pivot.

## Linear continuation

The same construction proves S(k)=k/(W+1) for V+2≤k<W,
now for every r≥d+1. Use A with mass p=k/(W+1) and D with mass
1−p. All A pivots are retained. The d,d+1 ordinary counts are
k−1,k−2 in A and k,k in D. Adding the first retained pivot in A
gives mean k−p=Wp on each middle layer. All higher layers and
feasibility are solved on A. The J pool in A consists of every
nonpivot, so its shadow together with the pivot is the full H layer.
Consequently H can be filled and a collision replaced even at k=W−1.
Its pair argument is unchanged. The J count V−1≤k−3 satisfies
the same depth bounds. All lower count inequalities remain valid since
p≤k/W. For d=2,3,4 use the earlier finite checks. The converse is
the odd two-reference cap. The boundary theorem supplies k=W, and the
deterministic result supplies W+1.

## Nine labels, 4 through 38

[frontier.py](../research/uncertainty/frontier.py) computes the following
exact values. The proof uses a finite integer recurrence and rational
coverage tests outside Lean. The rank hypothesis for the converse is
r≥8 for k=4 through 12 and r≥7 for 13 through 38.

* At k=4 the value is 43/1608. At k=5 it is 156/4337.
* For 6≤k≤38 set z9=1, z8=max(1,10/(k−3)),
  z7=(36+z8)/(k−2), z6=(84+z7)/(k−1).
  The value is 2k/(253+z6).

The dual uses a weight per rank-j defect and a weight per threshold
through j, with the final threshold denoting feasibility. The arrays
are in prices. At a leaf one can earn at most one defect together with
its preceding threshold or feasibility alone. A rank-j probe sends all
lower defects and thresholds below j to failure. It sends at most one
surviving rank-j defect there. All others pass. The recurrence maximizes
over possible hits even when their joint geometry is unrealizable.
A constant probe can be deleted. This gives an upper bound on the weighted
score of every tree and hence every lottery. Division by total weight
gives the claimed values by exact evaluation.

At 6–38 the rows generalize Band. The mass reaching pivot j is p times
zj for j≥6. Termination before the top reserves a guess. At k=12,38
the exhausted ordinary layer needs the same free-guess transfer as in
Band, now at ranks 8,7 respectively. The checker reconstructs each
pool, maximizes the depth over replies, checks every singleton and the
pair orbits under the pivot stabilizer, and checks feasibility. On
unreached layers with defaults the hypothetical pivot is still defined.

### Four and five probes

The exact integer schedules are small_modes and scheme. Their probabilities
are multiplicities over 1608 and 4337 respectively. The tree builder
implements each rank split. It starts at five except for 185 four-query
tickets starting at four. The four-pivot is a uniform child of the
five-pivot. Ordinary fours are other children. On failure of four,
query the first triple. Passage scans the remaining triples with a final
guess or the four-pivot as fallback. Failure searches inside that triple.
When two pairs are specified the first pair contains the extra singleton
or empty panel. A first-pair failure compares it to this extra panel.
Passage tests the second pair against the first triple as fallback.
With one lower panel it is compared directly to that triple. At five
and above, passage proceeds upward and failure scans the preceding
ordinary layer. Every ordinary member lies inside the next pivot, if
present. Thus reaching a failure at a lower pivot or passing a parent
cannot skip a retained minimum. A sacrificed pivot conflicts only with
ordinary answers of its own rank. The complementary default at rank nine
handles the top-only failure. The sentinel −1 denotes feasibility.

All choices commute in law with label permutations. The exact counts
of protected singletons aggregated over tickets at ranks 0–9 and
feasibility are

    4   43 387 1548 3612 5418 5418 3612 1548 387 43 43
    5   156 4181 8674 13104 19656 19656 13104 5616 1404 156 156

Below four use a fixed witness. At four fix a witness x. Conditional on
a different pivot y being another minimum, a retained ticket wins and
x was ordinary with probability at most one. For the gain estimate
when x was not already counted, at most three of four remaining
children are sampled at budget four. At budget five up to four are
sampled, but a specified x differs by one swap from y and the fifth
label of the parent is uniform among five choices. Thus for either
budget the conditional probability of x being ordinary is at most 1/5.
The retention mass is greater than 4/5, which more than offsets any
loss from sacrificing y.

For ranks j≥5 the next parent is sampled by choosing an ordinary
candidate other than the pivot uniformly, then adding a uniform absent
label. This gives a parent probability proportional to the number of
eligible children. Sampling the requested ordinary subset uniformly
among those children cancels this factor. Each nonpivot has the same
conditional inclusion probability. Terminal layers use uniform samples
directly. At ranks 6–8 the retention mass is p, so one witness outside
the pivot already has average conditional coverage p. At five use two
witnesses when the pivot is outside the minimum set. Given inclusion of
the first, its parent is uniform among its four extensions. At most one
contains the second, and terminal sampling without replacement has
conditional overlap at most 1/4 as well. The union thus earns at least
7/4 times the single ordinary rate, which check_small verifies suffices.
When the pivot belongs to the minimum set use retention. Rank nine has
no ties.

### Replay and limitations

Run from the root with Python 3.10 or later.

    python research/uncertainty/frontier.py
    python -m pytest tests/test_middle.py
    bash formal/check.sh

For the other implementation checks run test_ladder and test_staircase in the same suite.
The branch replay for budgets four and five checks one realization per
ticket. Generality over label draws uses the containment and symmetry
arguments above. The larger rational-band generator is exponential in d.
All random interfaces assume uniform choices. Full replay of the finite
fixed-budget witnesses in the Lean kernel, equivalence of the Python
implementations, the lower-success expected curve and external priority
assessment remain open.
