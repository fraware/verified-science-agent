# What changes when a verifier sees the evidence?

## SciTab

We ran an exploratory three-class benchmark over all 1,224 [SciTab](https://aclanthology.org/2023.emnlp-main.483/) claims. Each example received one out-of-fold prediction. Neither the PDF locator nor the deterministic numerical checker produced these classifications. Both operate on different inputs. The earlier [eight translations](evidence-review.md) remain separate. Those examples and the label frequencies were already known.

| Input | Correct | Accuracy | Macro F1 |
|---|---:|---:|---:|
| Training majority | 457 | 37.34% | .181 |
| Claim alone | 681 | 55.64% | .555 |
| Claim plus table overlap | 701 | 57.27% | .573 |
| Same model with another group's table | 641 | 52.37% | .525 |

The paired model predicted support for 117 refuted cases and 115 insufficient cases. Substituting evidence changed 267 predictions. The other 957 stayed fixed. These outcomes caution against treating label accuracy as evidence of reasoning.

We grouped 80 papers into 78 connected components by paper identity, repeated normalized claims, table identifiers and identical cell grids. Five GroupKFold splits keep each component intact. Near duplicates could remain. TF-IDF word unigrams and bigrams with minimum document frequency two and logistic regression fit only on training folds. The paired model adds lexical overlap, numeric overlap, any missing number and complete nonempty numeric inclusion. The swapped condition replaces each test table with the next different component's table in cyclic test order. This deterministic stress test reuses some tables and measures sensitivity to mismatching. Original labels describe the original pairs only.

Paired accuracy minus claim-only was +1.63 percentage points (95% interval −1.52 to +4.30). Against swapped inputs it was +4.90 points (+0.53 to +9.94). Percentile intervals resample 78 groups with replacement 10,000 times, seed 42, weighting observations equally within each draw. Predictions stay fixed. Training variability and alternate swaps remain outside these intervals. The gain over claim-only remains inconclusive. The [predictions](../examples/study/predictions.csv) use 0 for support, 1 for refutation and 2 for insufficient evidence. [Confusion matrices](../examples/study/scores.json) have gold rows and predicted columns.

### Sensitivity to the choice of replacement table

One component occupies 176 of 245 test rows in fold 0. No one-to-one swap within that fold could move each row outside its component. We repeated the substitution 100 times, sampling donor rows uniformly with replacement from other components in each test fold (seed 2317). The script reconstructs the paired model and checks every prediction against the original ledger before applying swaps.

Across these repetitions the median number of changed predictions was 261 of 1,224 (range 250–274). Median agreement with the original labels was 648 (range 634–658). These are observed ranges over random draws. They describe a fixed overlap classifier, with no inference about LLM reasoning. The swaps also leave many features unchanged. [All 100 draws](../examples/study/sensitivity.json).

## Ten AI Scientist preprints

[Source snapshot](https://github.com/SakanaAI/AI-Scientist/tree/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers). Across 97 pages Poppler 25.03.0 produced 235 candidate statements, 213 with at least one lead. These counts measure output volume. Precision and recall await independent annotation. The [inventory](../examples/study/inventory.json) pins every PDF. Fifteen purposively selected numerical predicates yielded ten matches and five conflicts under stated readings. Selection followed inspection. No paper-level error rate follows.

| Paper | Reading and outcome |
|---|---|
| Adaptive dual scale | Three KL decreases. Moons increases from .090 to .093. Run attribution remains open. |
| Data augmentation | Under fewest steps, division agrees and the two other rankings conflict. [First seven comparisons](evidence-review.md). |
| Dual expert | Dino KL falls from 1.060 to .650 with diversity loss (p. 9). Table 1's .873 concerns another configuration. Runs 0, 4 and 1 respectively reproduce those values. |
| GAN diffusion | Circle training takes 265.29 vs 52.93 seconds with gradient penalty (p. 5). Direction only. |
| Grid noise | Multi-scale without L1 has the lowest printed mean MSE, .5473 (p. 7). |
| Layerwise LR | Division reaches 99% in fewer steps, 1923.3 vs 4200 (p. 6). No elapsed-time inference. |
| MDL correlation | One archived permutation trial crossed early. See below. |
| Multi-style | Shakespeare inference slows from 666.51 to 411.93 tokens/s (pp. 6–7). |
| RL adaptation | Consistently lower validation loss fails on Shakespeare, 1.4665 vs 1.4655 (p. 4). Run 1 improves on the other two datasets. This is a direction check, with no inference about statistical significance. |
| Weight initialization | Xavier takes 863 vs 2363 steps on addition (pp. 2, 9). |

### When the mean hides a failed trial

[Page 6](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/mdl_grokking_correlation.pdf#page=6) describes failure to reach 95% within 7,500 steps. [Training code](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/mdl_grokking_correlation/experiment.py#L337-L381) initializes both thresholds to 7,500 and records strict crossings. [Run 4](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/mdl_grokking_correlation/run_4/final_info.json) matches all eight rounded Table 2 entries. Its permutation trials record 7,500, 7,040 and 7,500 at 95%, then 7,500, 7,170 and 7,500 at 99%. The three individual files in the same directory, `final_info_permutation_0.json` through `final_info_permutation_2.json`, agree with the summary for both thresholds. They come from the same experiment. The capped means round to 7,347 and 7,390. A value at the cap is ambiguous. One early crossing refutes universal failure. Failure of the average accuracy or of reliable convergence remains compatible with these data. The matching run is inferred. No training rerun or author confirmation.

## Reproduce

Use Python 3.12 and Poppler's pdftotext on PATH. From the project root in a fresh virtual environment run

```bash
pip install -e . numpy==2.5.5 scipy==1.18.1 scikit-learn==1.7.2 threadpoolctl==3.8.0
git clone https://github.com/XinyuanLu00/SciTab.git
git clone --filter=blob:none --no-checkout https://github.com/SakanaAI/AI-Scientist.git
git -C AI-Scientist checkout 22eb79b747d6df6cef821d495b5e99996c9771ee -- 'example_papers/*.pdf'
python scripts/scitab_full.py SciTab replay
python scripts/swap_sensitivity.py SciTab > replay/sensitivity.json
python scripts/paper_scan.py AI-Scientist > replay/inventory.json
python scripts/check_runs.py AI-Scientist > replay/runs.json
for file in scores.json predictions.csv sensitivity.json inventory.json runs.json; do diff examples/study/$file replay/$file || exit 1; done
vsa locate AI-Scientist/example_papers/mdl_grokking_correlation.pdf --out leads.json
vsa support examples/study/papers.json --out audit.json --html review.html
```

The locator ranks up to three caption windows (24 layout lines on each side) by reference, shared numeric tokens and page distance. It skips self lines for overlap. Layout, watermarks, OCR, multi-column text and split tables affect extraction. Numeric tokens lose sign and unit context. Inspect the PDF and relevant code before binding values manually. Use trusted text PDFs in an isolated environment. The 32 MiB input and 45 second timeout do not bound Poppler memory. Outputs contain source excerpts. Keep restricted documents private.

## Independent replication

Send reviewers only the pinned upstream links and a blank worksheet. Record paper, page, statement, comparator, unit, metric, trial aggregation, source coordinates, code revision, calculation, interpretation, verdict and uncertainty. Collect two independent readings per disputed case before revealing predictions. Preserve original submissions. Route disagreements to a third reader and publish both readings with consent. Report abstentions separately. No independent judgments are included here. Reserve any discovery announcement for a reproduced result, with a link to the reviewer record and author response when available.
