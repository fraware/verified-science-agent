# Did the uncertainty estimates reach a published figure?

**Yes, in one traceable case outside the original scalar count.** We reconstructed Figures 2 and 3 of the Multi-Style Adapter example from archived summaries. Each reconstruction matches all 720,000 RGB pixels in the corresponding PDF image. The figures illustrate two distinct mechanisms. One uses a nested error estimate. The other silently draws zero-length error bars.

This is an internal reconstruction at [revision 22eb79b](https://github.com/SakanaAI/AI-Scientist/tree/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers). The ten documents are public AI-generated example preprints. Identical images establish compatibility with the archived calculation. They cannot establish a unique execution history. No model was retrained.

## A nested field reaches Figure 2

The [PDF, page 8](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/multi_style_adapter.pdf) shows a style consistency bar for Shakespeare. The [run 4 vector](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/multi_style_adapter/run_4/final_info.json) contains three seed-level means of approximately 0.98333, 1.00000 and 0.91667. Their mean is 0.96667. Three different uncertainties accompany that same centre.

| Source | Half-width |
|---|---:|
| Figure 2 reconstruction and nested archive field | 0.01200137 |
| Printed Table 2, page 7 | 0.0192 |
| Conventional sample SEM across the three values | 0.02545875 |

The [aggregation code](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/multi_style_adapter/run_4.py#L771-L784) divides population SD by three. The [plotting code](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/multi_style_adapter/plot.py#L98-L122) passes that nested value to the error bar. The conventional sample SEM is 2.12 times as large. This quantity is descriptive here. Treating the seeds as independent replicates would need further justification.

The [original audit](README.md) excluded six structured entries. This example comes from one of those six. It adds no evidence that any of the **345 scalar fields** previously identified reached a plot. For runs 0–3 the archived plotting logic substitutes zeros for missing style scores. Those zeros do not represent measured failures.

## A key mismatch reaches Figure 3

For the speed comparison on page 9, [line 135](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/multi_style_adapter/plot.py#L129-L147) looks for a key ending in `_mean` inside the error mapping. The archive uses `_stderr`. The lookup falls back to zero for all 15 bars. Five Shakespeare estimates are nonzero in the archive. The other ten have only one observation each, for which a sample SEM is undefined.

| Changed input with all centres held fixed | Figure 2 differing pixels | Figure 3 differing pixels |
|---|---:|---:|
| Reconstruct archived plotting choices | 0 | 0 |
| Force all widths to zero | 153 | 0 |
| Correct speed key only | — | 244 |
| Substitute sample SEM where estimable | 204 | 2,946 |

Counts compare each full RGB raster to the exact image embedded in the PDF. Axis scaling also responds to changes. Pixel counts are diagnostic, never effect sizes. The speed ranking is unchanged. Check the [image hashes](trace/figures.json) and [renderer](figures.py).

In [Table 2](trace/style.csv), all 15 printed centres have matches at displayed precision. Eight positive half-widths accompany singleton vectors. None of the 13 positive widths match the associated archive estimate. The five positive widths with multiple observations also differ from sample SEM. The Shakespeare adapter row matches run 3 for loss and speed and run 4 for style. No single archived run matches that whole row. Rounding alone does not identify provenance. The two zero widths agree with archived singleton zeros.

## A significance claim depends on unreproduced widths

The [weight initialization example, Table 1, page 9](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/weight_initialization_grokking.pdf) uses reported 95% intervals to argue for significant differences. [Plot labels](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/weight_initialization_grokking/plot.py#L74-L79) map five methods to runs 0–4. All 20 centres match rounded means across three capped step counts. The budget of 7,500 also acts as a default when a threshold crossing is absent.

**None of the 19 nonzero half-widths reproduce** using the archived error or conventional sample SEM, either directly or multiplied by 1.96 or the 97.5th percentile of Student's t with two degrees of freedom. The remaining zero comes from three identical capped values. The table does not specify enough detail to rule out other methods. These checks do not establish that the archived formula generated the intervals.

For example, the orthogonal permutation trials took 4,340, 2,280 and 7,010 steps. The table prints 4,543 ± 298. The sample SEM is 1,369 and the conventional t half-width is 5,891. A symmetric t interval is a diagnostic here. Its assumptions are questionable for censored times with three observations.

All eight Xavier and orthogonal comparisons have lower mean capped times than the default. We evaluated two-sided sensitivity to assumptions, using absolute mean differences, before any multiplicity correction.

| Assumptions | Nominal p below .05 out of eight |
|---|---:|
| Independent samples, Welch t | 5 |
| Paired by index, paired t | 3 |
| Exchangeable labels, exact permutation | 0 |
| Exchangeable pair signs, exact sign flips | 0 |

With three values per arm, complementary allocations imply a two-sided minimum of 2/20 = .10. With three pairs, sign inversion gives a minimum of 2/8 = .25. Each comparison attains these minima. Neither exchangeability nor pairing has been established. These exploratory checks distinguish direction from inferential strength. They do not prove an absence of effects. See the [interval ledger](trace/intervals.csv), [test ledger](trace/sensitivity.csv), [NIST confidence intervals](https://www.itl.nist.gov/div898/handbook/eda/section3/eda352.htm) and [SciPy permutation conventions](https://docs.scipy.org/doc/scipy/reference/generated/scipy.stats.permutation_test.html).

## Which baseline supports the claimed reduction?

The [grid-noise preprint](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/grid_based_noise_adaptation.pdf) reports a KL divergence reduction of up to 41.6% in the abstract. Page 2 reports 36.8% on line and 22.5% on moons in the context of comparison with standard diffusion models. Its [notes](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/grid_based_noise_adaptation/notes.txt) and [plot legend](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/grid_based_noise_adaptation/plot.py#L40-L45) identify run 0 as baseline, run 3 as multi-scale and run 4 as multi-scale with L1.

| Dataset | Run 0 | Run 3 | Run 4 | Reduction 3 → 4 | Reduction 0 → 4 |
|---|---:|---:|---:|---:|---:|
| Line | .156923 | .311222 | .196535 | +36.851% | −25.243% |
| Moons | .094559 | .136015 | .105398 | +22.510% | −11.463% |

Positive means lower KL. All five alternatives to run 0 increase KL on both datasets. The largest improvement over run 0 across any of the four datasets is 15.47% on circle. None of the 120 within-dataset ordered contrasts rounds to a 41.6% reduction. The notes at line 50 describe a 41.6% decrease on moons from run 2 to 3. Those values imply a 41.70% increase.

For the page 2 pair, 3 → 4 uniquely minimizes the maximum absolute discrepancy across both tasks. Its worst discrepancy is 0.050510 percentage points. This falls just outside the half-unit tolerance of 0.05. The next closest pair misses by 4.367 points. As a post hoc sensitivity check, truncating toward zero to one decimal reproduces both page 2 percentages for 3 → 4, uniquely. Truncation does not reconcile the abstract with any of the 120 reductions. It also leaves the direction against run 0 unchanged. This check is separate from the CLI half-unit rule. Neither the comparator nor the formatting convention used by the authors is established. These are stored measurements. Additional unarchived runs or another comparator could change the interpretation. Compare [all 120 changes](trace/changes.csv) and [30 candidate pairs](trace/pairs.json).

## Could weighting explain Table 1?

[Try the offline replay and check a stronger bound allowing a different run on each dataset](table1/).

[Page 7, Table 1](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/grid_based_noise_adaptation.pdf) lists baseline KL **0.4409** and multi-scale + L1 KL **0.3473** across four datasets. These centres imply a 21.2293% reduction. Allowing half a unit in the last place in either direction gives 21.2090% to 21.2496%. We check the printed centres. The ± terms are separate from rounding precision.

**Two checks rule out a common weighted average of the archived KL values.**

1. For positive baseline vector x and candidate y, let m and M be the smallest and largest component ratios yᵢ/xᵢ. Then mx ≤ y ≤ Mx coordinatewise. Every shared coordinatewise nondecreasing, positively homogeneous summary F with F(x) > 0 satisfies m ≤ F(y)/F(x) ≤ M. Apply F to the inequalities and divide by F(x). Even the most favorable dataset yields only a 10.0091% reduction for run 4. Across all five alternatives the maximum is 15.4661%. This excludes the table ratio even for a shared median or maximum.
2. For shared nonnegative weights summing to one, attainable pairs of centres form the convex hull of the four dataset points (xᵢ, yᵢ). Restrict the first coordinate to [0.44085, 0.44095]. The second coordinate reaches its extrema at original points inside this strip or where a segment crosses its boundary. Testing all pairs includes every edge. Every additional crossing is itself attainable. Convexity fills the interval. Its intersection with [0.34725, 0.34735] is necessary and sufficient under this closed rounding convention.

| Candidate against run 0 | Lowest attainable KL | Highest attainable KL |
|---|---:|---:|
| Run 1 | 0.426641 | 0.483942 |
| Run 2 | 0.437465 | 0.481051 |
| Run 3 | 0.407294 | 0.588774 |
| Run 4, matching label | 0.421451 | 0.501576 |
| Run 5 | 0.414266 | 0.478900 |

Replay with `vsa baselines research/uncertainty/trace/aggregate.json`. The [input](trace/aggregate.json) uses decimal strings. The [output](trace/bounds.json) preserves exact fractions. A null range means no weights reproduce the reference. A passing ratio check alone is inconclusive. The feasibility flag tests both centres together, including ties at the rounding boundary.

The result assumes archived measurements as given and the same aggregation for both models. It leaves open recomputation from pooled samples, model-specific weights, other trials and undocumented transformations. It does not estimate statistical significance or establish how the table was generated.

The [experiment notes, line 71](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/grid_based_noise_adaptation/notes.txt#L71) describe a 36.8% decrease on line and a 9.8% increase on moons against run 3. The second direction conflicts with the archived values. An [intermediate draft](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/grid_based_noise_adaptation/20240805_104019_grid_based_noise_adaptation_aider.txt#L2621) explicitly associates both reductions with the baseline. The final PDF uses different wording. Treat the draft as revision history only.

## Scope and reproducibility

We screened all ten PDFs for numerical ± expressions and parsed the ten plotting scripts for literal `stderrs` keys. Only the Multi-Style Adapter script contained that literal. The [inventory](trace/inventory.csv) counts 62 printed occurrences, including repeats. We examined 35 uncertainty cells and two further KL centres plus the KL contrasts. Remaining occurrences are outside that cell audit. A literal search misses dynamic lookup. None of the ten folders includes the raw all_results.npy trajectories needed to recompute the learning curves. The pinned [baseline](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/launch_scientist.py#L173-L185) and [experiment feedback](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/ai_scientist/perform_experiments.py#L62-L67) paths pass means to their respective summaries. Other information paths remain possible.

From a source checkout with Python 3.12 and Git, use a separate environment. The rendering stack is pinned because pixel identity is sensitive to fonts and library versions. The scripts use data from Git objects, parse Python as text or syntax and never execute archived code or deserialize pickles.

```sh
set -eu
d=$(mktemp -d)
python -m venv "$d/env"
. "$d/env/bin/activate"
s=research/uncertainty
python -m pip install -r "$s/trace-requirements.txt"
export PYTHONPATH="$PWD/src"
git clone --filter=blob:none --no-checkout https://github.com/SakanaAI/AI-Scientist.git "$d/source"
python "$s/downstream.py" "$d/source" "$d/out"
python "$s/figures.py" "$d/source" > "$d/out/figures.json"
diff -ru "$s/trace" "$d/out"
```

For external replication, first reconstruct the PDF inputs and identify candidate estimators independently. Freeze the results before reading this project's ledgers. Record prior exposure, software versions, disagreements, unexplained cases and alternative comparator choices. Independent review remains outstanding.
