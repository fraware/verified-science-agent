# What does the archived standard error measure?

[Follow the uncertainty into the published figures and tables](downstream.md)

**In 345 of 421 distinguishable fields, the saved value matches the population standard deviation divided by the number of trials.** These fields occur in 30 summaries across six of ten [AI Scientist examples](https://github.com/SakanaAI/AI-Scientist/tree/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers). Five examples still contribute 285 such fields after excluding all run 0 summaries. This is an exploratory archive audit. No outside replication or novelty claim accompanies it.

## One traceable example

In the [permutation task, run 4](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/mdl_grokking_correlation/run_4/final_info.json), the three capped steps to exceed 95% validation accuracy are 7,500, 7,040 and 7,500. Their arithmetic mean is 7,346.67. The archive reports 72.2820 for the standard error. Applying the conventional sample SEM to the same three numbers yields 153.3333. The [archived implementation](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/mdl_grokking_correlation/run_4.py#L420-L424) uses NumPy's default standard deviation divided by the vector length.

Let $n$ denote the number of trials and $S$ the sum of squared deviations from their mean. The three conventions compared here are

| Computation | Value |
|---|---|
| Population SD divided by n | $\sqrt{S/n}/n$ |
| Population SD divided by square root of n | $\sqrt{S/n}/\sqrt{n}$ |
| Sample SD divided by square root of n | $\sqrt{S/(n-1)}/\sqrt{n}$ |

The ratio of the third to the first is $n/\sqrt{n-1}$. It equals approximately 2.121 for three trials and 2.5 for five. See [NumPy std](https://numpy.org/doc/stable/reference/generated/numpy.std.html) and [SciPy sem](https://docs.scipy.org/doc/scipy/reference/generated/scipy.stats.sem.html).

For threshold times, a value at the budget might represent a default or a crossing on the last evaluation. The calculation describes capped values. It cannot infer uncensored time to success. The companion [trial file](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/mdl_grokking_correlation/run_4/final_info_permutation_1.json) records an earlier crossing at 7,040, a 99% crossing at 7,170 and final accuracy 1.0. The three final accuracies average to 33.93% after rounding. That average and one successful trial are compatible.

## Where does the formula appear?

The pinned [grokking template](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/templates/grokking/experiment.py#L403), [nanoGPT template](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/templates/nanoGPT/experiment.py#L708) and [nanoGPT lite template](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/templates/nanoGPT_lite/experiment.py#L706) already contain the first formula. Inheritance from shared code is a plausible explanation. Establishing causal lineage for any run needs its generation history. Counting matches as independent agent mistakes would be unjustified.

## Coverage and exclusions

The pinned tree has 59 run summaries. Thirty-five contain fields in a task-level `stderrs` mapping. We compare every such entry to its corresponding trial vector. File identity is SHA-256 over unmodified source bytes. We treat two estimates as numerically equal within relative tolerance 1e-8 or absolute tolerance 1e-14. Only a unique match identifies a formula.

| Field type | All files | Identical file contents counted once |
|---|---:|---:|
| Population SD / n | 345 | 302 |
| Population SD / √n | 76 | 76 |
| Conventional sample SEM | 0 | 0 |
| Constant vectors | 124 | 103 |
| Singleton vectors | 96 | 88 |
| Empty vectors or structured objects | 29 | 29 |
| Total | 670 | 598 |

The deduplicated inventory contains 54 files. The first row spans 26 distinct files. In the full first row 337 vectors have length three and eight have length five. The last row comprises 23 empty vectors and six nested style summaries. We excluded all 249 uninformative or ineligible entries from the primary denominator.

| Example | Population SD / n in run 0 | Later runs |
|---|---:|---:|
| MDL grokking | 13 | 97 |
| Weight initialization | 13 | 84 |
| Layer-wise learning rates | 13 | 64 |
| Multi-style adapter | 4 | 20 |
| RL learning-rate adaptation | 4 | 20 |
| Data augmentation | 13 | 0 |

Counts represent fields. Multiple metrics share observations, experiments share templates, and some values recur across distinct files. Treating the 421 estimates as independent trials would overstate precision. Numerical agreement identifies a compatible computation. It does not show which code executed in every run, establish independent seeds, or show that the papers used the saved fields in error bars, significance tests or conclusions. No inference about the prevalence of errors in AI-generated science follows from this sample.

[Inventory](results/archives.csv) · [Per-field audit](results/fields.csv)

## Reproduce from the source tree

Use Python 3.10+ and Git from the repository root. The following commands download public artifacts and read JSON. They execute no upstream experiment code. A partial Git clone retrieves missing objects on demand.

```sh
set -eu
d=$(mktemp -d)
git clone --filter=blob:none --no-checkout https://github.com/SakanaAI/AI-Scientist.git "$d/source"
s=research/uncertainty
python "$s/replay.py" "$d/source" "$d/rebuilt"
diff -ru "$s/results" "$d/rebuilt"
python "$s/crosscheck.py" "$d/source" "$s/results"
```

The first implementation uses standard-library statistics. The second uses 60-digit decimal arithmetic and sums squared differences over unordered pairs. Their sum equals $nS$. Both implementations check the pinned archive. These checks are internal.

For independent replication, a separate analyst should first enumerate the pinned summaries, record eligibility, compute convention matches independently, then freeze their results before opening the ledgers. Reconcile disagreements by file hash, task and field. Report the duplicate-file and baseline exclusions separately. Check each published figure and its generation path before extending this finding to any paper. Keep interpretations and permission to attribute them separate from arithmetic agreement.
