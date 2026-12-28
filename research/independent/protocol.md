# Evaluation protocol

The extractor is frozen at 8947e3c. No training or prompt selection on measured outcomes. Public development examples are external to VSA development. They are potentially present in model training data. The two papers inspected during schema discovery are excluded. Reserve about one fifth of remaining paper identifiers by the published hash rule. Do not score those papers in this run.

## Extraction

Use the entire expert-labeled test file from detecting-scientific-claim. Score each sentence independently with the frozen locator. A positive means at least one candidate. Evaluate a digit-only baseline and all-positive baseline. These abstracts include claims outside VSA's quantitative scope. This estimates sentence selection, excluding layout and OCR errors.

## Localization

Use original supported SciClaimEval records with an identifiable numbered caption and a public PDF. Compare top one and top three caption identifiers against the annotated target using extracted claim text matched by normalized containment (shorter at least 80% of longer, minimum 20 characters). Count all returned links for precision, one correct hit at most per query for recall. Missing extractions are misses. Report conditional retrieval on matched claims separately. Report coverage relative to all eligible claims. The upstream dataset is not an exhaustive annotation of every claim in the PDFs.

## Evidence intervention

Use the first 32 distinct papers in hashed sample order with nonidentical serialized table pairs of at most 1,800 characters each. Use the same claim against each paired table plus a table-withheld control. Do not present gold, filenames, original order identifiers or metadata to the model. Use both answer mappings with greedy binary decoding in independent contexts. Report correct pairs under each mapping and both mappings, correct individual decisions and reversals of answer meaning when letter assignments change. Never count either presentation of the same claim as independent replication. This tests compact quantized Qwen3 models in a forced-choice setting. The withheld input has no correct answer.
