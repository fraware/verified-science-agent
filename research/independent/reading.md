# How much evidence does a reviewer recover?

The original locator linked 13 first-choice captions correctly in 221 queries. The new ranking recovered 65 at the same candidate count in each of 79 PDFs. The increase of 52 consists of 56 gains and four losses. These are development results. The same papers motivated the changes. No reserved paper was scored.

## Use

```sh
vsa locate paper.pdf --reading-order --max-claims 30 --out shortlist.json
vsa locate paper.pdf --reading-order --out complete.json
vsa locate paper.pdf --out layout.json
```

Use a new output path for each run. Poppler supplies raw content order, which sometimes differs from human reading order. The new schema records the PDF digest, page, one-based raw line spans, references, nearby rows, shared terms and numbers. Follow each lead to the original page. Rank scores express review priority only. The optional limit applies to a whole document after extraction. The full report retains source order. The original interface and frozen locator remain unchanged.

The reading pass joins text across lines within pages, handles abbreviations and decimal points, and selects comparative, quantitative and result-like statements. Each candidate gets up to three leads. Ranking favors cited captions, then references from the previous sentence, then term and numeric overlap adjusted for distance. Numeric overlaps exclude the candidate's own lines. The shortlist favors direct references, percentages or decimal measurements, comparisons and evidence overlap. Ties use source order. These features sometimes reward references to unrelated numbers, multi-column artifacts or caption text. Unicode normalization and unsigned numeric matching lose information. A lead needs visual inspection for units, sign, metric, aggregation and scope.

## Matched review workload

| Method | Candidates | First hits / links for aligned queries | Link precision | Recall over 221 |
|---|---:|---:|---:|---:|
| Original layout | 2,561 | 13 / 17 | 76.47% | 5.88% |
| Ranked, same count per PDF | 2,561 | 65 / 76 | 85.53% | 29.41% |
| Full reading order | 11,818 | 101 / 137 | 73.72% | 45.70% |

The budget for each paper is its original candidate count. The example limit of 30 illustrates usage. The evaluation uses the [actual per-paper counts](recovery/volume.csv). The paired gain at equal volume is +23.53 percentage points (descriptive 95% paper-cluster interval +16.41 to +31.51). Same candidate count is a proxy for effort. Review time was not measured.

The full pass aligned 137 candidates, 127 exactly after normalization. Requiring exact normalized equality leaves 93 first-choice hits. With the original containment rule, three leads recover 124 targets out of 221 at 30.62% precision over 405 links. The original rules with only raw text ordering recovered 32 first hits. Relative to that ablation the full pass gained 74 and lost five. See the [query ledger](recovery/queries.csv) and [totals](recovery/report.json).

**Link precision covers aligned queries only.** The underlying annotations do not exhaust the PDFs. The 11,818 candidates include statements outside the labeled queries. The ratio 101/137 must never be used as precision across the full output. The original [evaluation](README.md) describes the exclusions, matching rule and public development sample. We reuse the same 10,000 paper bootstrap draws and seed 42. Intervals exclude adaptation bias.

On [2,933 individual abstract sentences](recovery/abstracts.csv), the reading mode returned 1,596 with 419 true positives, 26.25% precision, 73.38% recall and F1 .387. The original achieved .076 F1. The trained reference remains substantially better at .659 F1. This broad benchmark includes qualitative claims. Use the [prospective protocol](custody.md) for evaluating numerical results against exhaustive labels.

## Replay

Follow the [data preparation guide](reproduction.md) through PDF download. From the repository root in the same shell run

```sh
python "$s/recovery.py" "$d" "$d/claims/dataset/test_labels.json" "$d/recovered"
diff -ru "$s/recovery" "$d/recovered"
python -m pytest -q tests/test_reading.py
```

Use trusted text PDFs in isolation. Both modes cap input size at 32 MiB and check extracted output size after Poppler completes. The 45-second timeout does not cap memory. The JSON contains excerpts from the source. Keep private documents and their outputs under the same access controls.

## Failure reconstruction

Run `python research/independent/failures.py /tmp/vsa-failures` and compare summary.json with [the pinned summary](failure_summary.json). The two CSVs allow inspection by paper. Among 221 links, 65 survived at rank one, 36 correct first choices fell outside the budget, 23 targets ranked second or third, and 13 fell outside the top three among matched claims. For the other 84 links there was no matched claim. Normalized raw text contained 35 of those targets. This observation alone does not identify a parser defect.

Among 2,933 sentence decisions, 1,177 were false positives and 152 were false negatives. The two tasks have different denominators. These development cases inform alignment and budget experiments and must stay outside the prospective cohort.

## Optional triage ranking

Use `vsa locate paper.pdf --reading-order --max-claims 30 --triage --out triage.json` for a shortlist oriented toward recall. Inspect the caption and original PDF before relying on any lead. Omit `--triage` for the default ranking. The two score scales are ordinal and differ.

We held the per-paper candidate count and caption ordering fixed. On the same 79 development papers, five-fold predictions grouped by paper recovered 81 of 221 first links (36.65%), compared with 65 (29.41%) for the default. We gained 18 and lost 2. The paired change was +7.24 percentage points (descriptive 95% paper bootstrap interval +3.11 to +12.03). Among aligned queries that returned a link, precision fell from 65/76 (85.53%) to 81/105 (77.14%). Both methods shortlisted 2,561 statements. The extra 29 aligned returns include 13 additional incorrect links in net terms. Review time was not measured.

Each fold fits logistic regression on candidates with leads from the other four folds. A positive means an annotated claim matched the candidate and the first caption matched its target. The remaining candidates serve as unlabeled background coded zero. This predicts recovery under this annotation scheme, not scientific validity. Features cover references, sentence structure, measurements, caption overlap and location. The CLI uses the fit over all 79 development papers, with coefficients multiplied by 10,000 and rounded to integers. Intercepts do not affect ordering. Unlinked candidates come last, with ties in source order.

The original failure analysis informed feature choice. Grouping prevents the same paper from training its own fold model. It does not undo that development exposure. The interval holds the fold predictions fixed and omits training variability and adaptation bias. No unseen-paper performance is claimed.

### Reproduce the comparison

Follow the PDF download steps above. Use a separate Python 3.12 environment with the repository installed, Poppler 25.03.0 and the following numerical dependencies. No training dependencies are needed for the CLI.

```sh
python -m pip install numpy==2.3.5 scipy==1.17.0 scikit-learn==1.8.0
OPENBLAS_NUM_THREADS=1 python "$s/triage_eval.py" "$d" "$d/triage"
diff -ru "$s/triage" "$d/triage"
```

[Per-query predictions](triage/triage.csv) · [Coefficients and metrics](triage/triage.json)
