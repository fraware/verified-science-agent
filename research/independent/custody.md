# Prospective independent evaluation

Status — No prospectively collected external judgments. Public data and synthetic tests do not count toward this collection.

The public reserve is useful for a later regression check. An unseen benchmark needs a custodian independent of this repository, new documents and protected answers. The following procedure targets English sentence selection and links to numbered captions. It does not evaluate OCR, sentence segmentation or semantic support.

1. Before sampling, deposit the exact executable, configuration, dependencies and allowed inputs with the custodian. Freeze the scoring program and sample size. Reject systems with online access or adaptive updates. Record the time and digest of each freeze.
2. Enroll documents first written after the freeze with permission for local evaluation. Require provenance, source version, author attestations and conflict declarations. Check for previous versions, shared data, near duplicates and overlap with all public training and evaluation sources. Keep related research groups together. Enroll consecutive eligible contributions and log every exclusion before seeing predictions. Report domains and counts. Keep manuscripts off public infrastructure until disclosure is authorized.
3. For each paper, segment the complete Results section in reading order before labeling. Include negative sentences. Preserve original page and line spans and a crosswalk to the PDF. Use all eligible sentences. Resolve duplicate boilerplate by a documented rule before preparing the manifest. For a first feasibility study seek 30 distinct papers from at least three research groups. Treat this as a pilot and estimate cluster variability before sizing a confirmatory study.
4. Two readers independently classify each sentence. Mark true for a quantitative empirical result about the present study, including comparisons or thresholds. Exclude hypotheses, method settings, literature summaries and future work. For a positive, list every numbered table or figure in this paper reporting the relevant measurement, including contradicting measurements. Use an empty list for no such measurement. Separately record justifications and ambiguity. A third reader adjudicates all differences before seeing system outputs. Preserve the initial forms.
5. The custodian runs the frozen system locally on the original documents with the source-to-sentence mapping and records one decision per sentence with at most three distinct caption IDs. The evaluator receives neither labels nor reviewer notes. Record failures as empty predictions and publish coverage. Freeze outputs before unsealing adjudications. Retain all files with independent timestamps.
6. Report micro precision and recall on all sentences and on (sentence, caption) pairs. Include both disagreement counts, paper-cluster intervals, exclusions and changes during adjudication. Never tune on this cohort. Use a new cohort for the next confirmatory run.

## Offline files

Use a private working directory outside the repository. Input documents are a JSON array of objects with a canonical source identifier in `source` and an ordered array of strings in `sentences`. Put previously used source identifiers in `excluded.txt`, one per line. Include all studies, reserves, annotated demonstrations and aliases. The tool checks exact source IDs and repeated normalized sentence text within the new batch. It cannot certify provenance, independence or freedom from near duplicates.

```sh
python custody.py prepare documents.json excluded.txt private-batch
python custody.py score private-batch/manifest.json first.json second.json final.json system.json
```

Record the printed batch digest externally. Use a separate copy of the blank form for each role. Set a distinct reader identifier, retain every ID in order, and fill each boolean and list of captions such as `["Table 3","Figure 1"]`. Keep the manifest and provenance crosswalk under the custodian's control. The digest binds the ordered sentence text only. Record PDF and crosswalk digests separately. The scorer rejects missing rows, altered consensus, malformed captions and reused role names. A role name does not authenticate a person.

## Frozen PDF run

For a private cohort add a lowercase SHA-256 field named `pdf_sha256` to each document before enrollment. Record the ordered source list, PDF digests, code revision, Poppler version, decision rule and blank manifest digest externally before opening any labels. Name each private PDF by its digest with the extension .pdf. From the study directory run the following with a custodian-controlled working area.

```sh
python custody.py prepare documents.json excluded.txt private-batch
python prospective.py documents.json private-batch/manifest.json private-pdfs system.json
python custody.py score private-batch/manifest.json first.json second.json final.json system.json
```

Run the middle step before unsealing any reader form. The runner receives source sentences and PDF bytes only. Extraction operates on each complete PDF. For scoring, require unique exact normalized sentence alignment within its own paper. Ambiguous or absent spans count as empty predictions. This measures coverage on supplied Results sentences, including negatives. Report unaligned output separately. Claims outside the annotated sections have no labels. The runner fails closed on changed bytes, repeated PDFs or extraction errors. Log failures before scoring and follow the registered empty-prediction rule for failed papers under independent supervision. Never remove failed documents from denominators. The attached audit metadata stays private. No submissions have yet been registered.
