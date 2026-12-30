# Independent reconstruction brief

Give this page alone to a reviewer who has not seen the numerical conclusions. Prior exposure must be disclosed. Separate an original reconstruction from a rerun of an existing implementation.

## Material

Use [the paper, page 7](https://github.com/SakanaAI/AI-Scientist/blob/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/grid_based_noise_adaptation.pdf#page=7) and the [archived experiment directory](https://github.com/SakanaAI/AI-Scientist/tree/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/grid_based_noise_adaptation) at revision 22eb79b747d6df6cef821d495b5e99996c9771ee. Read the six final_info.json summaries as decimal text. Check the label mapping from the plotting file. Do not execute upstream code. Record SHA-256 digests, the transcribed KL centres, precision and the run mapping you infer. List alternative interpretations and missing information.

## Questions to answer before inspecting VSA

1. Give each printed centre a closed half-unit interval at its last printed decimal. Separate any printed uncertainty widths from rounding. Which conclusions depend on using closed endpoints?
2. For the baseline and multi-scale L1 rows, test whether one probability distribution over datasets fits both intervals. Repeat with the candidate allowed any convex mixture of archived runs on each dataset, including the reference.
3. Enlarge both intervals by the same nonnegative e on each side. Allow two probability distributions over datasets at total variation distance at most t. Find the feasible region in (e,t) for both comparisons. State whether each boundary is attainable. Include lower bounds and explicit distributions. Check the endpoints and at least one interior point using a second calculation.
4. With one common dataset distribution, determine the smallest symmetric interval expansion for all four printed KL entries. Test each plausible single-scale mapping separately. Give evidence for feasibility at the proposed minimum and impossibility below it.
5. Identify a plausible alternative analysis for which the assumptions break. State what further original material would resolve it. Do not infer the authors' actual procedure from mathematical compatibility.

## Return record

Record reviewer, affiliation, conflicts, prior exposure, date in UTC, source hashes, environment and complete commands. Include the implementation, exact calculations, residuals, unsuccessful attempts and a verdict per question (confirmed, contradicted or indeterminate). Timestamp and preserve the original report and its digest before opening the repository results. Keep subsequent reconciliation separate. Record permission for attribution and redistribution explicitly. An internal cross-check or a successful CI job does not count as external review.
