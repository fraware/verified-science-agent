# Does the evidence support the comparison?

## Scope

This audit covers a hand-selected group of seven quantitative assertions
from two public [AI Scientist](https://sakana.ai/ai-scientist/) preprints.
The goal is to make each interpretation and its counterevidence inspectable.
Selection followed inspection. These counts do not estimate an error rate.
Neither paper was retrained. The underlying run files are author-supplied.

## Case 1 · DualScale Diffusion

[Preprint](https://sakana.ai/assets/ai-scientist/adaptive_dual_scale_denoising.pdf)
· [Results and interpretation](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/adaptive_dual_scale_denoising/latex/template.tex#L553-L601)
· [Plot labels](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/adaptive_dual_scale_denoising/plot.py)
· [Run 4](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/adaptive_dual_scale_denoising/run_4/final_info.json)
· [Run 5](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/adaptive_dual_scale_denoising/run_5/final_info.json)

Interpret each stated improvement as lower KL divergence relative to the
baseline. Compare the four rows labeled Improved Weight Network at the
published precision. The last two columns show the authors' archived means
rounded to three decimals.

| Dataset | Baseline | Printed result | Run 4 | Run 5 | Printed direction |
|---|---:|---:|---:|---:|---|
| Circle | 0.354 | 0.345 | 0.345 | 0.350 | Supported |
| Dino | 0.989 | 0.862 | 0.862 | 1.019 | Supported |
| Line | 0.161 | 0.153 | 0.153 | 0.150 | Supported |
| Moons | 0.090 | 0.093 | 0.093 | 0.094 | Contradicted |

The Moons change from the printed baseline is +3.33%. The direction survives
rounding at three decimals. The paper and plotting code identify the improved
network as Run 5. All four printed results agree with Run 4, labeled Weight
Visualization, and none agree with Run 5. On Dino, using Run 5 changes the
direction of the comparison. The table and archive alone do not establish
why the labels differ. An author clarification or different archive version
could alter the run-level interpretation. The browser evaluates the printed
table only. The run comparison is a separate provenance check.

## Case 2 · Accelerating Mathematical Insight

[Preprint](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/data_augmentation_grokking.pdf)
· [Table 1](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/data_augmentation_grokking/latex/template.tex#L364-L383)
· [Conclusion](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/data_augmentation_grokking/latex/template.tex#L428)
· [Plot labels](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/data_augmentation_grokking/plot.py)

Interpret the concluding per-operation rankings as fewest mean steps to 99%
validation accuracy across the five strategies printed in Table 1. This is
an explicit reading of “best”. An alternative objective needs a new audit.

| Operation | Conclusion under this reading | Lowest printed mean | Result |
|---|---|---|---|
| Addition | Combined 15%, 920 | Combined 30%, 793 | Contradicted |
| Subtraction | Negation, 1,343 | Combined 15%, 1,057 | Contradicted |
| Division | Negation, 1,443 | Negation, 1,443 | Supported |

All 15 printed values equal the nearest integer to the mean of archived
per-seed step counts for Runs 0–4. A separate 20% condition omitted from
the table is excluded. No statistical superiority is inferred from rankings.

## Replay contract

Copy [papers.json](../examples/support/papers.json) as a template. Each
claim names a source, scope, metric, unit and candidate. The evidence row
includes a citation URL, a human-readable locator and decimal strings.
The pair operators `lower` and `higher` require a different reference.
`minimum` and `maximum` take a null reference and include ties. A supplied
value list is the entire comparison set. Missing operands, sources, or
mismatched units, scopes or metrics produce `insufficient`. The string
matcher cannot determine whether a human selected the right column.

Run from the installed checkout.

```bash
vsa support examples/support/papers.json --out audit.json --html review.html
vsa support audit.json --out replay.json
vsa support audit.json --strict
```

The last command returns 1 for any contradiction or insufficient result.
Malformed input or replay disagreement returns 2. Successful replay defaults
to 0 regardless of verdicts. The digest covers sorted, compact, ASCII-escaped
JSON input. Anyone editing both input and output can generate another valid
replay. Share the expected digest through a separate trusted channel.
A local citation entry does not establish that its link resolves. The viewer
embeds the input and results. Do not share confidential data. Scenarios
leave the original JSON unchanged. The CLI accepts structured numerical
claims and exported audits, not arbitrary PDF or free-text reports.

## Independent controls

[FinQA](https://finqasite.github.io/about.html) supplies expert annotations
under CC BY 4.0. Select every public dev and test program starting with
`greater(` and require exactly two numeric literals. Keep answers outside
the evaluator. Nine of 883 dev records and 19 of 1,147 test records qualify.
All agree. Test includes 12 yes and seven no labels, giving an always-yes
baseline of 12/19. The oracle program discloses the operation and operands.
This tests arithmetic execution only. It does not evaluate natural-language
understanding, evidence extraction, or scientific reasoning.

[TabFact](https://tabfact.github.io/) supplies a separate negative control.
The public test IDs reference 1,695 tables and all corresponding table files
exist. Across both raw annotation channels, 6,460 of 12,839 rows are labeled
entailed and 6,379 refuted. An always-support rule based on table presence
alone would miss every refutation. This is a null baseline, not VSA model
accuracy or a count of unique independent claims. Both external datasets
are public. A new, independently adjudicated scientific test set remains open.

Clone the public repositories with history containing the commits pinned
in [external_checks.py](../scripts/external_checks.py). Only git objects are
read. The script does not execute the upstream experiments.

```bash
git clone --filter=blob:none --no-checkout https://github.com/czyssrs/FinQA.git
git clone --filter=blob:none --no-checkout https://github.com/wenhuchen/Table-Fact-Checking.git
git clone --filter=blob:none --no-checkout https://github.com/SakanaAI/AI-Scientist.git
python scripts/external_checks.py --finqa FinQA --tabfact Table-Fact-Checking --papers AI-Scientist > replay-external.json
diff -u examples/support/external.json replay-external.json
```

## Scientific and engineering audit

| Area | Finding | Action |
|---|---|---|
| Internal evaluation | 66 tasks, 36 questions, 37 of 37 identical fixture files across suites | Label as regression. Separate by source document before future collection. |
| Scoring | Changing all 46 positive cases to require an absent ID still yielded 46 passes on 4caf8f9 | Mandatory positive gold checks reduce this to zero. Preserve explicit negative controls. |
| Review | 15 probes receive half of the review coverage score | Report missing flags. Resolve whether the flags are joint requirements with curators. |
| Attribution | A valid evidence ID and report structure do not guarantee inference | Distinguish citation presence, executable predicates and semantic review. |
| Distribution | Older docs say 50 tasks and some historical examples use earlier schemas | Update quick start and generate current examples. Keep historical artifacts versioned. |
| Assurance | Offline CI does not establish live service behavior | Report connector skips separately. Retain the current signature trust boundary. |
| Reproducibility | Producer version affects bundle identity | Rebuild the retrospective example and verify historical bundles separately. |

### Competitive landscape

- [Elicit Reports](https://orion.elicit.com/solutions/reports) emphasizes literature synthesis and linked quotations. VSA should make a narrower check reproducible from transcribed evidence.
- [SciFact](https://aclanthology.org/2020.emnlp-main.609/) evaluates claim support, refutation and rationale selection. It is the relevant standard for future semantic work.
- [ALCE](https://aclanthology.org/2023.emnlp-main.398/) separates citation quality from fluency and correctness. VSA should publish separate coverage and accuracy measures.
- [statcheck](https://github.com/MicheleNuijten/statcheck) already recomputes reported statistical quantities. Numeric consistency checking has clear prior art.
- [Sakana](https://sakana.ai/ai-scientist/) discloses comparison errors and [Papoyan](https://isg.beel.org/wp-content/uploads/2025/07/AI-Scientist-in-Practice-Reproducing-and-Evaluating-Autonomous.pdf) examined replication. No priority claim is made for discovering this failure class.

The practical contribution here is a reviewer moving from conclusion to
printed values to archived run identity with a portable, editable comparison.
No head-to-head product performance or originality claim follows from this scan.

## Scientific table stress test

[Lu et al., SciTab](https://aclanthology.org/2023.emnlp-main.483/) provides
outside expert labels. The public dataset at revision
`217cfbd71ebf39ba26a0938f0d87a9fce560e0fe` has 1,224 entries. We inspected
short ranking statements and selected every claim shorter than 95 characters
with a whole-word match for “highest” or “lowest”, ignoring case. This is
an exploratory, post-inspection slice. The selection rule and manual
translations are ours. The original task labels are external.

[The adapter](../scripts/scitab_replay.py) supplies hand-chosen rows and columns
to the numeric checker. It initially emitted the predictions below before
we examined the labels. Public data and a single operator do not provide
independent custody. Program SHA-256 at first scoring was
`6cbbcd65044ace901d6744f9e76f562261126bb8ea52d99a1aa3b9cf5f57713d`.
The original prediction JSON including the final LF had SHA-256
`89b68a050c32489c2f1415af338fa7de0e0e3ca75439a2bf0d4e849608c9458d`.

| Zero-based items | Replay | Outside label |
|---|---|---|
| 35, 226, 237, 537, 1153 | Refutes | Refutes |
| 133, 551 | Abstain | Not enough info |
| 620 | Supports | Refutes |

Five of six attempted judgments agree. A constant “refutes” predictor
agrees on all six attempted cases. Neither abstention is a correct answer
by default. The two reasons are an unresolved metric identity and an exact
percentage outside the rank operators. This exercise found no evidence of
superiority. It evaluates manual translations, not automatic extraction.
Reviewers should keep both the class imbalance and repeated papers in view.

Item 620 is a useful unresolved scope case. [The source table](https://arxiv.org/pdf/1905.13324#page=6)
lists LRN at 70.11/78.83 in Base and 76.14/83.83 with ELMo.
The largest values across both columns are the enhanced LRN values.
In Base alone it loses. The replay used the former interpretation and the
published label remains unchanged. This motivates separate reporting of
predicate agreement and scope agreement. No annotation error is asserted.

```bash
git clone --filter=blob:none --no-checkout https://github.com/XinyuanLu00/SciTab.git
python scripts/scitab_replay.py SciTab > predictions.json
python scripts/scitab_replay.py SciTab --reveal > labeled.json
diff -u examples/support/scitab.json labeled.json
```
