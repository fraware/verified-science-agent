# Where does evidence retrieval fail?

[Reading-order results](reading.md) · [Cross-family panel](panel.md) · [Archive uncertainty](../uncertainty/README.md)

[Inspect the 15 published comparisons](https://vsa-evidence-review.infinitemarshmallow8.chatgpt.site) · [Evaluation protocol](protocol.md) · [Reproduce the study](reproduction.md) · [Independent collection](custody.md)

**The locator found a matching caption identifier for 220 of 221 queries. It linked the right caption first for just 13.** The gap points to a practical problem upstream of ranking. Only 17 annotated statements matched extracted candidates. Conditioning on those successes hides most of the misses.

We ran the frozen [v0.8.1 locator](https://github.com/fraware/verified-science-agent/blob/8947e3ccc10a48f27bb625020307c5c7dd8dc6f8/src/vsa/locate.py) against externally curated data. The project team ran the evaluation. Independent replication remains open. This study has no external registration. The 15 hand-investigated comparisons, the earlier [SciTab experiment](../../docs/full-study.md) and these measurements use separate evidence.

## Claim selection

The [Achakulvisut et al. biomedical abstract corpus](https://arxiv.org/abs/1907.00962) supplies 375 test abstracts with 2,933 sentences and 571 positive labels. Each input is a single pre-segmented sentence. The test measures broad scientific claim selection. VSA targets a narrower class of numerical statements. These measurements do not establish precision on that narrower class or full-document extraction.

| Selector | Hits / returned | Precision | Recall | F1 |
|---|---:|---:|---:|---:|
| Frozen VSA | 31 / 244 | 12.70% | 5.43% | .076 |
| Contains a digit | 180 / 1,113 | 16.17% | 31.52% | .214 |
| Every sentence | 571 / 2,933 | 19.47% | 100% | .326 |
| Supervised reference, exploratory | 412 / 679 | 60.68% | 72.15% | .659 |

The reference uses TF-IDF unigrams and bigrams and balanced logistic regression on 750 separate training abstracts. No paper IDs overlap. We removed two training sentences matching test sentences after case folding and trimming. This left 5,821 training sentences. We introduced the reference after observing the frozen scores and did no hyperparameter search. Its advantage here says little about transfer to numerical results sections.

[Sentence decisions](results/sentences.csv) · [Supervised reference](results/linear.csv) · [Totals](results/metrics.json)

## Claim-to-caption localization

We used [SciClaimEval](https://aclanthology.org/2026.lrec-1.864/) and its [public development release](https://huggingface.co/datasets/alabnii/sciclaimeval-shared-task/tree/55ec80b427d9b4eaff8ed9b537a1ea6cb5d665d7). From 727 single-evidence records, exclude 8 from inspected papers, 151 reserved, 264 modified, 19 lacking parseable caption identifiers and 64 lacking PDFs. That leaves 221 queries in 79 papers, covering 77.5% of the 285 otherwise eligible queries. Missing PDFs exclude PeerJ from the measured sample. This biases coverage toward machine learning and NLP.

| Retrieval | Hits / links | Precision | Recall over 221 | Recall over 17 matched |
|---|---:|---:|---:|---:|
| First lead | 13 / 17 | 76.47% | 5.88% | 76.47% |
| Up to three leads | 16 / 50 | 32.00% | 7.24% | 94.12% |

We align annotated text to the closest candidate by normalized containment, retaining ASCII letters and digits, minimum length 20 and length ratio at least .8. Leading ties favor earlier candidates. Partial matches, repeated captions, punctuation loss and PDF version changes introduce error. A hit means agreement on caption type and number, with at most one hit per query. Precision counts links for aligned reference queries only. Other extracted statements lack exhaustive labels. This design does not estimate precision over all proposed PDF links, page accuracy, cell accuracy or semantic entailment.

### Exploratory change to text ordering

Holding documents, rules and matching fixed, we changed Poppler from layout preservation to raw content order. Both modes feed the same sentence and ranking code. The comparison was motivated by the low observed recall.

| Outcome over 221 queries | Layout | Raw order |
|---|---:|---:|
| Normalized statement occurs in full text | 43 | 170 |
| Candidate aligns | 17 | 52 |
| Correct first lead | 13 | 32 |

Raw order recovered 20 first leads and lost one. The paired change in recall was **+8.60 percentage points** (descriptive 95% interval +4.76 to +13.40). We resampled 79 whole papers with replacement 10,000 times, seed 42, calculating the query-weighted difference each time. This interval excludes selection bias and post-hoc method choice. The change still misses 189 queries. It leaves the production default unchanged.

When supplied the annotated sentence directly, the selector fired on 102 of 221. Reading just the first explicit Table or Figure number from those 221 gold inputs returned 67 identifiers, all matching. Both checks rely on supplied gold sentences. Neither is an end-to-end baseline. Future comparisons should measure both precision and recall on a fresh exhaustive set before changing the default.

[PDF ledger and hashes](results/localization.csv) · [Paired cases](results/diagnostics.csv) · [Intervals](results/paired.json)

## What changes when the table changes?

We selected 32 distinct papers by hashed sample ID, one claim per paper. For each claim, SciClaimEval supplies a supporting and a refuting table. In 21 pairs cells change, in 11 rows or columns are swapped. The supporting table comes first in 18 pairs. Gold agrees across both upstream tasks. We render headers and cells as pipe-separated text, removing opening BOLD and ITALIC markers, and cap each table at 1,800 characters. The prompt sees one table at a time. No evidence ID, gold, caption or surrounding paragraph is supplied.

Each model makes 192 forced choices. For each claim we supply table one, table two and a withheld-table control. We repeat all three after switching which letter means support. The independent sampling unit is the paper. Neither the repeated prompts nor the two related models constitute independent replications. The withheld prompt has no correct answer.

**Neither model got both tables right under both answer mappings on any of the 32 claims.** Changing the meaning assigned to the letters changed the semantic verdict on 38 of 64 tables for Qwen3-0.6B and 58 of 64 for Qwen3-1.7B. This makes the choice of response format a material confound.

| Qwen3 | Letter meaning support | Correct tables / 64 | Correct pairs / 32 | Pairs reversed / 32 |
|---|---|---:|---:|---:|
| 0.6B | A | 34 | 3 | 1 |
| 0.6B | B | 32 | 3 | 3 |
| 1.7B | A | 30 | 1 | 3 |
| 1.7B | B | 32 | 0 | 0 |

A correct pair means accepting the supporting table and rejecting its counterpart. A reversed pair gets both wrong. All remaining pairs have the same verdict for both tables. Always assigning support scores 32/64 and zero correct pairs. The zero count under both mappings persists on the 23 self-contained claims and on the 16 remaining after filtering style markers. These nested subsets reuse observations.

The 23-case subset uses the upstream annotation that no further context is needed. Four other claims need context and five refer to other sources. Eight pairs retain bracketed UNDERLINE or closing style markers. Their presence or position could cue an answer. We also report the 16 self-contained cases free of those detected markers. Both subset analyses are exploratory. The task adapts the upstream problem to text-only binary decisions. Formatting loss, greedy one-token decoding, lack of abstention and the use of Q4_K_M weights from a single compact family limit interpretation. These scores do not estimate frontier-model performance or establish why a decision changed.

[Gold and table hashes](results/key.json) · [0.6B responses](results/qwen3-0.6b.jsonl) · [1.7B responses](results/qwen3-1.7b.jsonl) · [Full counts](results/scores.json)

## What remains unverified

The [reserve](results/reserve.txt) excludes 26 paper IDs with 151 records from scoring. The development data were public and accessible during preparation. Training exposure is unknown. A custodian still needs to collect new material after system freeze, obtain two independent annotations and adjudicate disagreements. The [offline workflow](custody.md) implements input binding and scoring. No new external assessments have been received.

Before publicizing a finding, seek a separate reproduction from original files, publish discrepancies and characterize any alternative interpretation. Numerical conflicts apply to the specified reading of a statement. They do not establish an error in the underlying experiment.
