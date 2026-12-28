# Cross-family evidence substitution

Status — The offline panel was generated. The archived compact-model decisions passed a second scoring implementation. No frontier inference or external model comparison has been completed.

After [preparing the pinned inputs](reproduction.md), run

```sh
python "$s/blind.py" "$d/inputs.json" --export "$d/panel.jsonl"
for run in "$s"/results/qwen*.jsonl; do
  python "$s/blind.py" "$d/inputs.json" --replay "$run"
done
python "$s/blind.py" "$d/inputs.json" --responses "$d/provider.json"
```

The last command needs an independently collected run. The UTF-8 panel has 192 prompts with SHA-256 `1a8e88e69afb970a897bd5c1292a1ea46dfaa10ecce22a1705383b53f52ed2e0` using LF. Keep each ID outside model context. Submit only the system and user strings in fresh sessions, in file order. No tools, chat history or feedback. Check source permissions before transmitting any table. Provider access and billing are separate from this offline evaluator.

Before execution, freeze at least two distinct model families, provider snapshot identifiers, decoding configuration, reasoning budget, run dates and spend ceiling. Keep original completions, billable usage and transport failures. Record a failed request as an empty string after the prespecified retry allowance. No selective retries of incorrect answers. Record provider constraints and any departures from the one-token local protocol. Compare like decoding conditions separately. Keep repeated presentations clustered by paper.

The response JSON object contains nonempty `provider`, `model_snapshot`, `date`, `operator`, `settings` and an array `rows`. Each row contains exactly one prompt `id` and raw string `response`. Rows are joined by ID. Missing, foreign or duplicate IDs abort scoring. Whitespace is trimmed. Other than A or B, completions count as invalid and fail strict pair scoring. The primary outcome is the number of papers with correct support and refutation under both mappings out of all 32. Report invalid rates separately. The sensitivity denominator counts only tables with two valid outputs. Withheld controls measure support preference. Public prompts and keys provide reproducibility. They cannot establish that a model has never seen the examples.
