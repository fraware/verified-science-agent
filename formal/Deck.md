# Optimal uniform search lotteries

A ticket is a deterministic yes/no tree. A uniform lottery draws one of N
indices, allowing repeated trees. At the optimal probability a/b in reduced
terms, b divides N. In fact, the number of successes on each valid oracle is
an integer in [0,N]. The nonempty set of those integers has a least element m,
even when the oracle type is infinite. If m/N exceeded a/b the same lottery
would improve the optimum. Thus m/N = a/b. See finiteValue and multiple in MinimumDeck, namespace VSA.Deck. This argument concerns uniform indices only.
It gives no comparable lower bound on the number of distinct trees with
arbitrary weights.

## Concrete kernel checks

For rank at least four, each row has a matching cap against arbitrary finite
real-weight strategies and a lottery using exactly the denominator.

| Labels | Budget | Success | Tickets | Module |
|---:|---:|---:|---:|---|
| 5 | 4 | 8/23 | 23 | K4 |
| 5 | 5 | 4/9 | 9 | K5 |
| 5 | 6 | 20/37 | 37 | K6 |
| 7 | 24 | 2/3 | 3 | K24 |
| 7 | 27 | 3/4 | 4 | K27 |

UniformDeck.verify checks legal queries, both branches of the depth bound,
the feasible case and a proof for every candidate minimum. A claim says that
a tree wins if x is optimal and, optionally, another panel passes. The
structural checker in Cover validates each claim. Audit.split partitions
the proof into the cases where another panel of the same size passes or
fails. Failure supplies another minimum. The lottery never pays for a proof
split. Each terminal count counts a ticket only once, regardless of ties.
The certificate theorems use kernel reduction. Sizes supplies the draw
functions and divisibility theorems. UniformDeck.operational relates the
output and query cap to every Boolean oracle agreeing on legal panels.

Runner uses one paid search and a list of free guesses. With a uniform index
the five-label guarantee is at least 1/9 success at cost at most 7/9 in
expectation. For seven labels the bounds are 1/27 and 23/27. The sum of
actual calls over indices is bounded separately on every input. The matching
high-success lines and their left endpoints are in FiveSeed and Endpoint
(rank at least three and four respectively). These endpoints do not describe
every lower-success segment. Uniform entropy is an input assumption.

## Seven-label construction beyond the concrete checks

The following is a mathematical argument with a Python witness search and
verifier. The additional decks have not been imported into Lean.

Write W for the common size of the two middle layers d and d+1, and
b = W+1-k. For b at least two, use N = (W+1)/gcd(k,W+1) tickets, of which
c = b/gcd(k,W+1) are short. A full ticket pays for successive pivots
from d+1 through the top until failure, keeping each pivot and feasibility.
It omits b panels on each middle layer. A short ticket queries just the common
pivot X of size d+1 before scanning. It omits b-1 panels on layer d and
b-2 ordinary panels plus X on layer d+1. It reserves a final free guess
on the first scan layer and discards higher ranks and feasibility.
Every ticket includes all lower layers.

List the d-panels cyclically c times. For d+1 use the same construction
excluding X. Cut each list into consecutive blocks of the stated ordinary
omission lengths. They fit because Nb-c = cW and Nb-2c = c(W-1).
Each panel is omitted c times, including X. Exchanging equal-rank panels
between tickets preserves those counts. The search tries exchanges and
pivot choices until every depth passes. There is no general termination
claim for this search. It succeeds for d=3 and k=23 through 34.

For k=W use W+1 tickets and common pivots X and Y at d+1 and d+2.
Ticket zero discards both pivots, keeps the higher continuation, and
includes every ordinary panel. Ticket one stops after X and defaults to Y
if the scan finds no failure. The other W-1 tickets keep all pivots and
feasibility. Across tickets 1 through W omit each d-panel once. Across
tickets 2 through W omit each ordinary d+1 panel once. All W full-length
tickets retain the upper ordinary panels. The depth test succeeds for W=35.

To check ties, fix a minimum rank. If its unique possible discarded pivot
is a minimum, choose it as witness. Otherwise choose any minimum. In every
ticket retaining the witness, earlier smaller pivots pass, and a failure
at the minimum rank is retained. When the scan reaches that rank, a
retained failing panel cannot have been removed by a passing superset.
The scan either finds a minimum or leaves it as the sole live guess.
All smaller panels pass. A default at the minimum rank also survives.
This proves coverage by the column count. Feasibility is counted separately.
The depth recursion maximizes over both replies, including inconsistent
paths. Combined with the odd cap k/(W+1), the verified counts give minimum
uniform sizes 36/gcd(k,36) for k=23 through 35.

Run `python research/uncertainty/uniform_band.py` from the repository root.
Use `game.execute(*plans[i], oracle)` on a uniform index with fixed labels.
The Python checks are separate from the Lean execution theorem. The
independent replay in deck_replay.py reads the literal Lean trees without
using any of their claims. It enumerates the five-label ideals and tests
for simultaneous losses along pairs of seven-label paths.
