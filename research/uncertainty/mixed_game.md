# Finite oracle games

## Results

The entries give the optimal worst-input probability of returning a correct minimum witness or feasibility verdict with a hard cap of k tests. All allowed oracle families include ties, the empty failure and the all-passing oracle. The game ends at the first cap giving certainty.

| n | r | k=0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 2 | 1 | 1/5 | 2/5 | 3/4 | 1 | | | | |
| 3 | 1 | 1/8 | 1/4 | 1/2 | 4/5 | 1 | | | |
| 3 | 2 | 1/9 | 2/9 | 4/9 | 3/4 | 1 | | | |
| 4 | 1 | 1/12 | 1/6 | 1/3 | 8/13 | 29/35 | 1 | | |
| 4 | 2 | 1/16 | 1/8 | 1/4 | 5/11 | 18/29 | 3/4 | 7/8 | 1 |
| 4 | 3 | 1/17 | 2/17 | 4/17 | 10/23 | 3/5 | 3/4 | 7/8 | 1 |

The difference at n=3, k=3 survives matching deterministic depth and width. A simple upper bound for rank two illustrates why. Consider eight equally likely oracles, each specified by its minimal failures.

- One world has no failures. One has only the whole triple.
- Three worlds each have just one pair.
- Three worlds each have one singleton and its complementary pair.

All eight require different outputs. An initial empty query provides no information. A singleton or triple splits the eight 1:7, allowing at most five successes with two tests left. A pair splits 4:4. On failure, the three singleton worlds and the tested-pair world remain. Each further informative query isolates one world. On success, the remaining alternatives are feasibility, the triple and the two other pairs. Again each informative test isolates one world. At most three in each branch can be solved. This gives 6/8. The rational solver supplies the matching mixture. At n=4, r=1, k=4 the forced-path upper bound gives 5/6. The actual value is smaller by 1/210.

The [machine-readable results](results/mixed_game.json) include 104 deterministic games. A cost list is indexed by the maximum query cardinality from 0 through n. Null denotes impossibility. The uniqueness switch restricts only the number of minimum-cardinality witnesses. Feasibility remains possible unless explicitly excluded. In this small range the uniqueness switch never changes deterministic depth. For unrestricted tests with feasibility allowed, [Unique.lean](../../formal/Unique.lean) now proves equality for all n ≥ 2 and r ≥ 1.

## Checking optimality

[mixed_game.py](mixed_game.py) generates antichains of minimal failures. Each terminal action corresponds to the worlds accepting its proposed answer. To price a candidate adversary distribution, the program maximizes weighted success by dynamic programming. It compares all terminal actions and every informative query, combining the two child success sets by disjoint union. The state records the exact set of possible worlds and the remaining depth. Losing some worlds deliberately is allowed.

Each new column represents a deterministic tree followed by uniform random relabelling of its inputs and outputs. A column's success on an orbit equals the fraction of that orbit solved by the underlying tree. A probability vector over orbits defines an adversary uniform within each orbit. Searching all deterministic trees against that adversary bounds every strategy, including asymmetric ones.

HiGHS proposes probabilities. The program reconstructs fractions, checks exact normalization and nonnegativity, and recomputes the worst success of the candidate mixture. It then uses integer-weighted dynamic programming over all possible responses to bound success against the proposed adversary. A value is reported only if those bounds agree exactly. Reconstruction failure or a stalled rational gap stops the run. The search code and stored table are external to Lean. The generic reduction to finite real mixtures at a rational threshold is proved in [Risk.lean](../../formal/Risk.lean).

[flow_check.py](flow_check.py) instead enumerates Boolean truth tables and solves a sparse LP without using symmetry. Each action at a reachable state carries probability mass. An internal choice sends equal mass to both children, since probabilities describe a distribution over trees before observing replies. For any one input exactly one child is followed. Summing compatible terminal mass gives that input's success. The program checks 29 entries with k≤4 at tolerance 10⁻⁸. This second check shares the HiGHS numerical solver, uses a different game formulation, and provides no additional rational certificate.

From the repository root with Python 3.12 and SciPy 1.17.0, use

```sh
python research/uncertainty/mixed_game.py > /tmp/mixed-replay.json
cmp /tmp/mixed-replay.json research/uncertainty/results/mixed_game.json
python research/uncertainty/flow_check.py
```

The exhaustive scripts are intended for n≤4. The nonsymmetric LP is much larger and can take several minutes. They are separate from routine CI. The direct search and small deterministic reference games run under pytest.

## Prior work and priority

- [Lovász and Recski, Theorem 9](https://dml.cz/bitstream/handle/10338.dmlcz/701272/WSAA_10-1982-1_18.pdf) already force every middle-layer query for matroid girth by hiding one missing basis. The newer argument charges successful guesses as well as distinguished alternatives along a single path.
- [Yao's minimax principle](https://cs.uwaterloo.ca/~eblais/cs860/w25/minimax) and the [Ben-David and Blais minimax work](https://cs.uwaterloo.ca/~s4bendav/publication/bb-23/) situate the distributional argument. Worst seed depth and worst-input expected length are different measures. Standard zero-sum games, column generation, probability symmetrization and linear elimination carry no originality claim here.
- [Selecting minimal sets for monotone predicates](https://www.sciencedirect.com/science/article/pii/S0004370216000035) studies inclusion minimality, including bounds under few minimal sets. [Angluin and Chen](https://www.jmlr.org/beta/papers/v7/angluin06a.html) use edge-detection queries for learning the hidden hypergraph. The present output specification allows tied shortest edges and includes feasibility.
- [Chain decompositions of the Boolean lattice](https://people.math.ethz.ch/~sudakovb/uniform-chain-decompositions.pdf) are classical. The conic criterion is a form of Farkas' alternative. Helly's theorem supplies the geometric dimension bound.

The candidates for independent assessment are the preserved exact cost under promised failure, the quantitative path bound paired with a sampled chain strategy, and the explicit finite separations between equal-width games. The targeted literature search does not establish priority. No external reproduction is represented here.
