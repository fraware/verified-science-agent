# Which dataset weights fit Table 1?

[Save replay.html](https://raw.githubusercontent.com/fraware/verified-science-agent/main/research/uncertainty/table1/replay.html) and open it locally. If the browser displays source text, use Save As and keep the .html extension. No installation, account or network is needed for the calculation. Use **Export evidence JSON** to preserve the selected comparison.

This is an internal, retrospective reconstruction. For an independent assessment, first read [page 7 of the paper](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/grid_based_noise_adaptation.pdf#page=7), infer the comparator from the [original files](https://github.com/SakanaAI/AI-Scientist/tree/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/grid_based_noise_adaptation) and freeze your own results before consulting this implementation.

## What the archive establishes

Table 1 reports KL centres of 0.4409 for the baseline and 0.3473 for the multi-scale model with L1. The [plot labels](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/grid_based_noise_adaptation/plot.py#L39-L46) identify runs 0 and 4. We treat both centres as rounded to four decimal places, including both endpoints. Reported uncertainty widths are separate from rounding precision.

| Allowed selection for the candidate | Minimum at a compatible baseline |
|---|---:|
| Run 4 | 0.421451 |
| Best single alternative run | 0.407294 |
| Different run on each dataset, including run 0 | 0.391743 |
| Upper rounding endpoint of the reported centre | 0.347350 |

The third row deliberately grants more freedom than the stated model comparison. Each candidate measurement and the corresponding baseline measurement receive the same nonnegative dataset weight. Weights sum to one. The result also applies to mixtures of archived KL values within each dataset. Computing KL after pooling predictions is a different operation. Other trials, different weights for each model and unrecorded transformations remain possible. No inference about statistical significance or intent follows.

## Check the bound by hand

Let x be baseline KL on one dataset and y the KL on that dataset for any of the six runs. All 24 pairs satisfy y ≥ 1.08x − 0.085. Multiply each inequality by its dataset weight and add. A baseline of at least 0.44085 forces candidate KL ≥ 0.391118, exceeding 0.34735. The coefficients were selected after inspection. The browser checks each inequality with integers.

## Why the exact minimum is attainable

Take the points for circle with run 3 and dino with run 0.

| Point | Baseline x | Candidate y |
|---|---:|---:|
| A | 0.35930819035619976 | 0.3037373791494471 |
| B | 1.060376674621348 | 1.060376674621348 |

The line through A and B has positive slope. The verifier checks every archived point is on or above it using exact fractions. Consequently every allowed average lies on or above the line, and its lowest possible height in the baseline interval occurs at the left endpoint. Put weight (0.44085 − xA) / (xB − xA) on B, the remainder on A and zero on line and moons. The resulting point lies on that line at precisely 0.44085. Its height is 0.39174267219162356 to displayed precision. With an open endpoint this would remain a lower bound.

As a cross-check, the verifier enumerates all 6⁴ assignments. For each assignment it checks original points inside the baseline interval and every pairwise segment crossing the boundaries. These include all vertices of the clipped convex hull. See the [single-run analysis](../downstream.md#could-weighting-explain-table-1).

## Verify from a source checkout

Use Python 3.10 or later in this directory. The verifier uses the standard library only.

```sh
python verify.py
python verify.py --report /path/to/Table1-evidence.json
git clone --filter=blob:none --no-checkout https://github.com/SakanaAI/AI-Scientist.git upstream
python verify.py --source upstream --report /path/to/Table1-evidence.json
```

The first command reads the embedded numerical records, never executing JavaScript. The last rebuilds the embedded data block in memory from six Git objects at revision 22eb79b747d6df6cef821d495b5e99996c9771ee and checks byte equality. A partial clone needs network access to fetch uncached objects. The page itself is the HTML source. Source records come from each run's final_info.json in the linked Sakana AI archive. The two printed centres must be checked against the PDF separately.

The JSON export identifies the selected run by number. Selection 6 denotes the per-dataset minimum across runs 0–5. The checker validates measurements, printed inputs, source hashes and integer certificate exactly. Browser weights, weighted totals and conditional ranges use absolute tolerance 10⁻¹². A consistent record does not authenticate a reviewer or establish prior independence. The checker does not attest that a local upload occurred.

To run the browser regression, install Playwright in a separate environment and pass a local Chrome or Chromium executable.

```sh
python -m pip install playwright==1.56.0
python browser.py /path/to/chrome
```
