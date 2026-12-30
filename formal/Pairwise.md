# When do pair checks suffice?

The question changes depending on what is fixed. A particular table can pass every pair by accident. A dataset can also have a structural guarantee that every pairwise-compatible table admits one joint explanation. The distinction matters when designing an audit.

## A reproducible example

Read the multi-scale L1 row on [page 7](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/grid_based_noise_adaptation.pdf#page=7). The [plot labels](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/grid_based_noise_adaptation/plot.py#L39-L46) identify [run 4](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/grid_based_noise_adaptation/run_4/final_info.json). Take the four dataset vectors in order circle, dino, line, moons. Ask whether one nonnegative distribution over them reproduces the four arithmetic means within a closed half-unit of their last decimal place. Printed ± widths are separate.

| Metric | Centre | Half-unit |
|---|---:|---:|
| Evaluation loss | 0.5938 | 0.00005 |
| KL divergence | 0.3473 | 0.00005 |
| Training seconds | 79.20 | 0.005 |
| Inference seconds | 0.1975 | 0.00005 |

The table below gives approximate weights. [Row.lean](Row.lean) gives the exact fractions and checks the equalities in `center_votes`.

| Omitted metric | Circle | Dino | Line | Moons |
|---|---:|---:|---:|---:|
| KL | 0.272122 | 0.227201 | 0.274968 | 0.225708 |
| Training | 0.235884 | 0.157417 | 0.256800 | 0.349899 |
| Inference | 0.383770 | 0.111881 | 0.433483 | 0.070866 |

Each distribution reproduces the other three centres exactly. Every pair occurs in at least one triple. In each coordinate, at least two of the three achievable vectors equal the printed centre. Their coordinatewise median is thus the printed vector itself.

**Why the median fails.** Write K, T, I for KL and the two times in seconds. Every archived dataset satisfies

$$ K + 0.19 T + 80 I > 31.20928. $$

Any common weighted mean inherits this inequality. The maximum over the printed intervals is only
$0.34735 + 0.19(79.205) + 80(0.19755) = 31.20030$.
The score was selected retrospectively. [The test](../tests/test_joint_row.py) verifies this short separator and solves all 15 nonempty subsets with rational arithmetic. The only failures are the triple K, T, I and its four-metric superset.

**How fragile is this result?** The stronger Lean certificate uses a supporting plane through circle, dino and moons. Its two time coefficients are negative. The largest permitted times give the smallest lower bound on KL. A feasible mixture attains that bound. Solving the same inequality for inference time gives a second attained optimum.

| Keep fixed | Smallest compatible value | Extra beyond upper rounding limit |
|---|---:|---:|
| Both time intervals | KL 0.4088826395 | 0.0615326395 |
| KL and training intervals | Inference 0.1983615867 s | 0.811587 ms |

These are separate three-metric calculations. Neither optimum imposes evaluation loss. Both use the archived values as exact decimal inputs. Timing variation of less than one millisecond matters here. An unarchived trial, distinct weights by metric, pooled predictions or a different run mapping would change the question. This internal, retrospective exercise cannot identify the original computation or establish misconduct, sampling error or prevalence.

## When a smaller conflict disappears

Keep evaluation loss, KL, training time and the inference lower endpoint fixed. Increase only the inference ceiling by δ ≥ 0 seconds. Write a = minI − inferHi and b = fullI − inferHi, with exact constants in [Row.lean](Row.lean). The endpoints below are rounded for display.

| Extra allowance | Smallest failing subset |
|---|---|
| 0 ≤ δ < a (about 0.811587 ms) | KL, training, inference |
| a ≤ δ < b (about 1.170929 ms) | All four metrics. Every triple passes. |
| b ≤ δ | None |

At exactly **1 ms** of additional allowance the four datasets realize the sharp four-constraint Helly bound. This is a retrospective perturbation of one endpoint. The original printed row lies in the first regime. The interval length of about 0.359343 ms measures sensitivity to the chosen cap. It has no statistical interpretation.

**Why the answer changes.** The three-metric optimum assigns zero weight to line. Imposing the loss interval changes the optimizer. On the four datasets, inference time satisfies the affine identity

$$ I \\approx 0.408147502 + 0.005909477 L - 0.014769356 K - 0.002623637 T. $$

Here L denotes evaluation loss and the coefficients shown are rounded. The identity with exact coefficients holds for every mixture. Its smallest possible right side uses the lower loss endpoint and both upper KL and training endpoints. The corresponding mixture is feasible, with weights approximately (0.3820743, 0.1124760, 0.4311571, 0.0742925). This gives a minimum inference time of 0.198720929488 seconds. The loss constraint accounts for the extra 0.359343 ms. At the lower threshold the KL and timing triple becomes feasible, while the other triples retain their original witnesses.

The Lean theorems `fullMin`, `thresholds`, `hiddenWindow` and `oneMillisecond` certify attainment, both equivalences, the half-open interval and its concrete interior example. The exact minimax solver independently checks the triples and full row at both endpoints, one picosecond below each and at the interior example.

### A fixed witness for an entire range of caps

For a finite family of convex constraints in dimension d, vary one constraint monotonically with a real cap. Assume the joint optimum r is finite, attained, and every smaller cap fails. Then **one fixed subset containing the varying constraint and at most d others has exactly the same threshold**. This statement needs neither continuity in the cap nor unique optimizers.

Indeed, if each subset of size at most d + 1 worked at some smaller cap, the largest of these finitely many caps would still be strictly below r. By monotonicity every small subset would work there. Helly would give a joint solution, a contradiction. A subset failing at every lower cap must contain the varying constraint since all unchanged constraints fit at r. This is `Compatibility.criticalSubset`, a specialization of the Helly approach to optimization discussed by [Amenta (1994)](https://doi.org/10.1007/BF02574379).

Moreover, if the unchanged panel is feasible, each minimal conflict after relaxation contains an earlier minimal conflict involving the varying index (`nestedConflict`). Thus the smallest failing size cannot decrease as the cap increases. A verifier that stops after repairing its first minimal conflict risks missing a larger one. Recheck the full panel after every repair. Here no three constraints certify the full threshold, even though three certify the original failure.

## Fixed report and sharp cutoff

Let there be n ≥ 1 datasets. A report i specifies a closed interval for a linear mean. Use the first d = n − 1 weights as coordinates, with the remaining weight equal to one minus their sum. Each constraint cuts the simplex by a slab. In [Compatibility.lean](Compatibility.lean), `from_data` proves this coordinate change and `convex_region` proves convexity. A conflict is an infeasible subset for which every proper subset is feasible.

- `hidden_iff` characterizes failure at any test budget k. All subsets of size at most k pass while the whole panel fails exactly when a conflict exists of size at most d + 1 and every conflict has size greater than k. At k = 2 include singletons. Finding one large conflict alone cannot rule out a second, smaller conflict.
- `cutoff` applies Mathlib's finite Helly theorem in any finite-dimensional real vector space. `panel_cutoff` specializes it to n datasets. It suffices to check up to n metrics. In an independently established lower-dimensional parametrization, the applicable bound is the parameter dimension plus one.
- `sharp` gives n metrics with intervals [0,1]. Metric i is n + 1 on dataset i and zero elsewhere. Any proper subset passes by concentrating on an omitted dataset. All n constraints together force each weight to be at most 1/(n + 1), contradicting unit mass. The construction works with positive interval width. In particular, even testing every triple is insufficient in general with four datasets.

The cutoff limits the size of a witness. Enumerating all such subsets can still be expensive. In a large table solve the full feasibility problem first, then remove redundant constraints until each remaining deletion restores feasibility. That gives an inclusion-minimal conflict, which need not have smallest cardinality.

## Fixed archive and arbitrary reports

Let S be a nonempty convex set of achievable vectors with finitely many real coordinates. For the archive take the convex hull of its dataset vectors. [Median.lean](Median.lean) proves equivalence of the following properties.

1. For **every** closed interval box, if each pair of coordinates meets its intervals at some point of S, one point in S meets all intervals. The pair witnesses can differ. Repeated indices include singletons.
2. Membership in S is determined by all two-coordinate projections. Every vector whose pairs are individually realizable belongs to S.
3. For any three points in S, their coordinatewise median is in S.

Singleton intervals give 1 → 2. For 2 → 3, fix two coordinates. Choose a point x attaining the first median. Interpolate the other two points to attain that same first coordinate. The second median lies between the resulting second coordinate and that of x. Interpolating again realizes both medians simultaneously. Applying property 2 finishes the argument.

For 3 → 1, use induction on the number of constrained coordinates. When at least three remain, select three distinct coordinates. Produce three solutions, each omitting a different one of those constraints. Each interval contains at least two corresponding values, hence contains their median. Closure puts this joint solution in S. This direction needs no convexity. The converse uses it. No full-dimensionality or strict interior assumption is needed.

See `projection_iff`, `universal_iff`, `hull_iff` and `counterexample`. Closure must hold on the entire convex hull. Checking triples of archived vertices alone is insufficient justification. A failure of closure already yields a failure with point intervals. The run 4 calculation separately verifies failure at the printed positive widths.

## Prior work and scope of contribution

The cutoff is classical [Helly theory](https://www.sciencedirect.com/science/article/pii/B9780444895967500171). The conflict formulation is related to [Gleeson and Ryan on minimally infeasible subsystems](https://www.math.ucdavis.edu/~deloera/MISC/LA-BIBLIO/trunk/RyanJennifer2.pdf). Here an entire reported interval counts as one constraint.

The projection argument belongs to the literature on majority operations and [2-decomposable relations](https://lmcs.episciences.org/1025/pdf#page=7). [Bodirsky and Mamino](https://arxiv.org/abs/1808.10068) study median-closed semilinear constraints over the rationals. [Kimura et al.](https://arxiv.org/abs/2401.06405) study related integer-point problems. The real convex hypothesis is substantive. For example, a binary relation always satisfies the point projection test while a nonconvex binary relation need not contain its coordinatewise medians.

We claim an application, a self-contained Lean derivation of the median criterion, a Helly specialization and a data-specific certificate. The review does not establish priority for a new general theorem or for the first observation of this example. The example was found after examining the archive. It is outside the frozen prospective study.

## Reproduce

From the repository root with Python 3.10+, Git and Elan installed, run

```sh
python formal/row.py
python -m pytest -q tests/test_joint_row.py
bash formal/check.sh
```

With a local clone of SakanaAI/AI-Scientist containing revision `22eb79b747d6df6cef821d495b5e99996c9771ee`, add `python formal/row.py --source /path/to/AI-Scientist`. The Python check compares six original JSON blobs, pins the run 4 digest and regenerates the source block. Lean checks the witnesses and inequalities without trusting the solver. Input transcription, units, run labels and the common-weight hypothesis remain outside the kernel. No external review is implied.
