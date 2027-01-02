# Verified Science Agent

Check numerical claims against cited evidence, inspect the source and replay the comparison offline.

[![CI](https://github.com/fraware/verified-science-agent/actions/workflows/ci.yml/badge.svg)](https://github.com/fraware/verified-science-agent/actions/workflows/ci.yml)
![Python](https://img.shields.io/badge/python-3.10%20%7C%203.11%20%7C%203.12%20%7C%203.13-blue)
![Version](https://img.shields.io/badge/version-v0.9.0rc1-orange)
![Schema](https://img.shields.io/badge/ScientificReport-1.3.0-blue)
![License](https://img.shields.io/badge/license-MIT-green)
![Benchmark](https://img.shields.io/badge/benchmark-66%20tasks-brightgreen)

<br>

[Research status](docs/research-status.md) · [Change history](research/history/README.md) · [Documentation](docs/README.md) · [Decision-time quick start](docs/decision-time-quickstart.md) · [API](docs/api.md) · [Benchmark](docs/benchmark.md) · [Signing](docs/signing.md) · [Changelog](CHANGELOG.md) · [Security](SECURITY.md)

## Release candidate · 0.9.0rc1

The current checkout is a release candidate. The last tagged release is [v0.8.1](https://github.com/fraware/verified-science-agent/releases/tag/v0.8.1). For candidate features install from this checkout with `python -m pip install .`. Run `vsa-table1` to check the archived certificate from an installed wheel, or `vsa-table1 --report Table1-evidence.json` to verify a browser export. The source distribution includes the research code, example bundles, inspector, and Lean project.

[Open the live investigation](https://vsa-evidence-review.infinitemarshmallow8.chatgpt.site/table1.html) · [Review the release candidate](docs/candidate.md)

## Could dataset weights explain Table 1?

[Download the offline investigation](https://raw.githubusercontent.com/fraware/verified-science-agent/main/research/uncertainty/table1/replay.html) and open the saved HTML in a browser. Choose **Best of six on each dataset**, then **Minimize at printed baseline**. The page uses embedded results and accepts all six original files for verification.

One AI Scientist example reports KL divergence of 0.4409 and 0.3473. With the baseline held to its printed precision, even choosing a different run on each dataset gives a minimum of **0.391743** under shared nonnegative weights. This retrospective calculation concerns the archived summaries. Pooled predictions or other trials need separate evidence. External replication remains open.

For all four reported KL rows together, a single dataset distribution needs at least **0.03363437 KL** of extra tolerance per side under either tested single-scale mapping. [Joint sensitivity and simultaneous bounds](formal/README.md#joint-uncertainty-and-reweighting).

If the two models use different dataset weights, at least **6.98%** of total weight must move for the named comparison to fit. Allowing a different archived run on each dataset lowers the threshold to **4.60%**. [Reconstruct both witnesses](research/uncertainty/table1/shift.json). These are sensitivity bounds under closed rounding intervals.

**Every pair fits, yet three metrics fail together.** In the archived multi-scale L1 run, each pair of four printed means has an exact dataset mixture. No single mixture fits KL and both timings even after rounding. With 1 ms added to the inference ceiling, every triple fits while all four metrics still fail together. The full row needs about 1.171 ms. [See the assumptions, three witnesses and Lean proofs](formal/Pairwise.md).

[Joint timing trade-offs and exact conflict search](formal/Projection.md) cover simultaneous changes in training and inference allowances. Two inequalities describe every subset of the four reports across the entire nonnegative timing plane.

[Executable Lean compiler and minimum representations](formal/Regions.md) · [Exact solver comparison](research/uncertainty/regions.md). In effective dimension r, reconstructing all conflicts from subset feasibility bits has sharp worst-case query order Θ(n^(r+1)) for fixed r.

[Smallest conflicts and signed affine representations](formal/Minimum.md) · [Pooled KL and larger solver trials](research/uncertainty/minimum.md). With only feasibility bits and fixed positive dimension r, finding one smallest conflict or certifying feasibility costs exactly C(n,r)+1 queries for sufficiently large n.

[Lean proof and sharp interval bound](formal/README.md) · [Check the proof and replay instructions](research/uncertainty/table1/) · [Inspect all six archived runs](https://github.com/SakanaAI/AI-Scientist/tree/22eb79b747d6df6cef821d495b5e99996c9771ee/example_papers/grid_based_noise_adaptation)

## Try a published comparison

[Investigate all 15 comparisons in your browser](https://vsa-evidence-review.infinitemarshmallow8.chatgpt.site) · [See measured extraction, localization and verifier performance](research/independent/README.md)

[Open the offline review](https://github.com/fraware/verified-science-agent/releases/download/v0.8.1/review.html) by downloading the HTML file and opening it in a browser. Select Permutation to compare the 7,500-step training budget with the three reported trial values. The control changes only the displayed scenario. The JSON export preserves the original claim.

[Study methods and trial records](docs/full-study.md) · [Release files](https://github.com/fraware/verified-science-agent/releases/tag/v0.8.1)

## Which baseline supports a reported improvement?

From a source checkout, install with `python -m pip install -e .` and compare two reported KL reductions with all 30 ordered run pairs.

```sh
vsa baselines research/uncertainty/trace/grid.json
```

The closest pair improves both measurements. Against the archive's labeled baseline, both get worse. [Check the numbers, plots and uncertainty estimates](research/uncertainty/downstream.md).

[Could dataset weighting explain the summary table?](research/uncertainty/downstream.md#could-weighting-explain-table-1) Run `vsa baselines research/uncertainty/trace/aggregate.json` to test every shared nonnegative weighting against both printed centres.

To audit your own report, copy [the input file](research/uncertainty/trace/grid.json). Use decimal strings for reported percentage reductions and positive measurements. Each run must include every metric. The command ranks pairs by their largest absolute error in percentage points. It checks compatibility within half the last printed unit using exact fractions. A close match alone does not establish which reference was used.

## Investigate a research PDF

Install with `python -m pip install -e .` and install Poppler for PDF extraction.

```bash
vsa locate paper.pdf --reading-order --max-claims 30 --out leads.json
vsa support examples/study/papers.json --html review.html --out audit.json
```

Inspect the ranked statements, page references and matched terms in `leads.json`. Remove `--max-claims 30` for the full reading-order pass. Omit both flags to reproduce the original layout mode.

On the same development papers, adding `--triage --contextual` to a bounded reading-order search recovered 91 of 221 first links, compared with 81 for triage and 65 for the default. Precision among aligned returns was 91/96. The rule was developed on these PDFs and abstained on nine matched queries. [Evaluation and limitations](research/independent/reading.md#contextual-caption-alignment).

On 79 development PDFs, the ranked mode recovered 65 of 221 annotated links first at the same candidate count per paper as the original mode, which recovered 13. The full pass recovered 101 at 4.6 times the review volume. [Methods and limitations](research/independent/reading.md) · [Archive uncertainty audit](research/uncertainty/README.md)

The offline viewer replays 15 manually specified comparisons across ten AI Scientist preprints. [Study, limitations and full SciTab replay](docs/full-study.md).

## Replay a numerical claim

A generated diffusion report describes an improvement on Moons. Its own
table shows KL divergence rising from 0.090 to 0.093. Check that comparison
and six others from two public AI-generated preprints, then change the
candidate or comparison in the offline viewer.

```bash
python -m pip install -e .
vsa support examples/support/papers.json --out audit.json --html review.html
vsa support audit.json --out replay.json
```

Open `review.html` in your browser. The [evidence audit](docs/evidence-review.md)
links the publications, archived results, methodology and independent controls.
These are selected comparisons. A structural report check leaves scientific
entailment open. The numeric checker evaluates explicit statements against
manually transcribed values.

## Overview

Verified Science Agent (VSA) turns scientific questions into inspectable `ScientificReport` JSON artifacts. Retrieval produces evidence. Generation produces claims. Validation checks claims against evidence. Models cannot invent source fields.

**Mission:** Scientific AI reports should be inspectable by engineers, readable by scientists, and shareable with reviewers — with signed or hashable outputs.

```mermaid
flowchart LR
  Q[Question] --> P[Subject parser]
  P --> C[Connectors]
  C --> E[Evidence ranking]
  E --> X[Claim extraction]
  X --> V[Validation]
  V --> R[Render / audit / review / export]
```

**Core rule:** retrieval → evidence · generation → claims · validation → checks against declared rules

### Claim boundaries (non-claims)

VSA packages and validates scientific evidence. It does **not**:

- authorize actions;
- execute tools or issue grants;
- certify scientific correctness.

Decision-time companions freeze evidence at a cutoff and export AKTA context with `authorization=none`. See [ADR 0001](docs/adr/0001-vsa-akta-scientific-memory-boundaries.md).

---

## Quick start

```bash
git clone https://github.com/fraware/verified-science-agent.git
cd verified-science-agent
pip install -e ".[dev,ui,pdf,signing,api]"
make demo && pytest && vsa benchmark
```

Or run the full suite in one step:

```bash
make acceptance
```

`make acceptance` runs a demo build, all offline tests, and the 66-task regression suite. Live connectors are never run in this gate (`VSA_ALLOW_NETWORK` unset; `pytest -m 'not live'`). The run writes `reports/acceptance_baseline.json` listing every skipped live connector.

<details>
<summary><strong>Typical workflow</strong></summary>

```bash
# Retrieve and build
vsa retrieve "BRCA1 c.68_69del"
vsa build examples/brca1_input.json --out reports/brca1_report.json --claim-mode rule

# Validate, audit, export
vsa validate reports/brca1_report.json
vsa audit reports/brca1_report.json --audit-mode rule --out reports/audit.json
vsa export reports/brca1_report.json --out-dir reports/bundle --audit-mode rule
vsa verify-bundle reports/bundle

# Attestation and review
vsa attest reports/brca1_report.json --out reports/attestation.json --subject-name report.json
vsa review start reports/brca1_report.json --reviewer you@example.com
vsa review approve-claim reports/brca1_report.json --reviewer you@example.com --claim C002
vsa verify-review reports/brca1_report.json

# Render, sign, serve
vsa render reports/brca1_report.json --format markdown --out reports/brca1_report.md
vsa sign reports/brca1_report.json
vsa serve --port 8000
```

</details>

```bash
make demo                      # build + validate + audit + export + verify-bundle
streamlit run ui/app.py        # interactive inspector with credibility warnings
```

### Decision-time companion (cutoff freeze + AKTA export)

```bash
vsa snapshot-evidence examples/decision_time/source_report.json \
  --cutoff 2024-01-01T00:00:00Z \
  --out reports/decision_time_bundle.json
vsa verify-decision-time-bundle reports/decision_time_bundle.json
vsa export-akta-context --bundle reports/decision_time_bundle.json --out reports/akta_context.json
```

In a source checkout, [open the offline inspector](docs/decision-time-quickstart.md#try-the-offline-inspector) or [use the read-only API](docs/api.md#decision-time-companions). Both verify the submitted bundle before exporting evidence.

Guide: [docs/decision-time-quickstart.md](docs/decision-time-quickstart.md) · Operator detail: [docs/operator-decision-time.md](docs/operator-decision-time.md)

---

## Features

| Area | What you get |
|------|----------------|
| **Artifacts** | Canonical `ScientificReport` schema (**1.3.0**), provenance hashes, export bundles |
| **Credibility** | ClinVar ambiguity alerts, metadata-only warnings, AlphaFold predicted-structure labeling |
| **Verification** | Schema + semantic validation, rule/hybrid audit, SLSA/in-toto attestation |
| **Review** | Human review workflow with verifiable event chains |
| **Decision-time** | Cutoff-frozen `DecisionTimeEvidenceBundle`, verify/compare, AKTA context export (`authorization=none`), append-only outcome links |
| **Benchmark** | 66-task regression suite with quality checks |
| **API** | REST server with optional `VSA_API_KEY` auth |

---

## CLI reference

### Build and retrieve

| Command | Description |
|---------|-------------|
| `vsa retrieve "question"` | Retrieve evidence from databases |
| `vsa build input.json --out report.json` | Build a full ScientificReport |
| `vsa extract input.json` | Extract claims (rule or LLM) |
| `vsa benchmark` | Run 66-task regression suite (`--live` for network) |

### Validate and audit

| Command | Description |
|---------|-------------|
| `vsa validate report.json` | Schema + semantic validation |
| `vsa audit report.json` | Scientific audit (rule + optional LLM hybrid) |
| `vsa compare report_a.json report_b.json` | Diff two reports |
| `vsa compare-audit audit_a.json audit_b.json` | Diff audit artifacts |

### Export and verify

| Command | Description |
|---------|-------------|
| `vsa export report.json --out-dir dir/` | Full bundle: report, audit, provenance, sources/, manifest |
| `vsa verify-bundle dir/` | Verify manifest hashes and attestation |
| `vsa attest report.json --out attestation.json` | SLSA/in-toto provenance attestation |
| `vsa verify-attestation report.json attestation.json` | Verify attestation digest |

### Decision-time and AKTA

| Command | Description |
|---------|-------------|
| `vsa snapshot-evidence input.json --cutoff ISO --out bundle.json` | Freeze evidence at cutoff (modes: retrospective / shadow / read_only) |
| `vsa verify-decision-time-bundle bundle.json` | Verify schema, cutoff, hashes, optional signature / trusted key |
| `vsa compare-cutoffs bundle_a.json bundle_b.json` | Informational cutoff diff (`--fail-on-verify` optional) |
| `vsa export-akta-context --bundle bundle.json --out ctx.json` | Export `AktaActionContext` (`authorization=none`) |
| `vsa link-outcome bundle.json --outcome-ref REF --out link.json` | Append-only outcome/calibration link (does not mutate bundle) |

### Review

| Command | Description |
|---------|-------------|
| `vsa review start report.json --reviewer NAME` | Start human review session |
| `vsa review approve-claim ... --claim C001` | Approve specific claims |
| `vsa review verify report.json` | Verify review chain hashes |
| `vsa verify-review report.json` | Alias for `review verify` |

Legacy flags remain supported: `vsa review report.json --reviewer NAME --approve C001`.

### Render, sign, and serve

| Command | Description |
|---------|-------------|
| `vsa render report.json --format markdown\|html\|json\|pdf` | Render report |
| `vsa hash report.json` | Provenance hash chain |
| `vsa sign report.json` | Ed25519-sign report provenance hash |
| `vsa verify-signature report.json` | Verify Ed25519 signature |
| `vsa serve --port 8000` | Start REST API (requires `[api]` extra) |

REST endpoint parity: [docs/api.md](docs/api.md)

---

## Scientific credibility

VSA enforces policies that make weak evidence hard to miss:

- **ClinVar ambiguity** — ambiguous queries capped to low reliability; `CLINVAR AMBIGUITY ALERT` in report warnings
- **Metadata-only papers** — `SCIENTIFIC CREDIBILITY WARNING` when all publication evidence is bibliographic only
- **AlphaFold** — summaries always declare predicted structure; never treated as experimental
- **Materials Project** — missing API key degrades with an explicit skip warning

Warnings surface in CLI output, markdown/HTML render, validation checks, and the Streamlit UI.

---

## LLM modes (optional)

Copy `.env.example` to `.env` and add API keys. Never commit `.env`.

```bash
vsa build examples/brca1_input.json --out reports/brca1_report.json --claim-mode auto
vsa audit reports/brca1_report.json --audit-mode auto
```

Rule-based modes require no API keys and are used in CI:

```bash
vsa build examples/brca1_input.json --out reports/brca1_report.json --claim-mode rule
vsa audit reports/brca1_report.json --audit-mode rule
```

The LLM auditor evaluates only claim text and cited evidence in the payload — it cannot introduce new sources.

---

## ScientificReport schema

Canonical artifact model (schema **1.3.0**, also accepts **1.0.0**, **1.1.0**, and **1.2.0**):

```
ScientificReport
├── subject
├── claims[]
├── evidence[]
├── methods[]
├── provenance
├── validation_results
├── human_review
└── generated_outputs
```

Package schema: `src/vsa/schemas/scientific_report.schema.json`  
Public mirror (byte-identical): `schemas/scientific_report.schema.json`  
Field reference: [docs/schema.md](docs/schema.md)

**Domains:** genomics variants, proteins, papers, chemicals, materials, experiments.

Companion schemas (additive, do not mutate ScientificReport): `decision_time_evidence_bundle`, `akta_action_context`, `integration_envelope`, `scientific_outcome_link` — all version **1.0.0**.

---

## Connectors

Read-only connectors with normalized evidence and file caching (`.vsa_cache/`):

| Category | Sources |
|----------|---------|
| Literature | OpenAlex, Crossref, PubMed, Europe PMC, Semantic Scholar |
| Genomics / protein | ClinVar, UniProt, AlphaFold DB |
| Materials | Materials Project (`MATERIALS_PROJECT_API_KEY`) |

Details: [docs/connectors.md](docs/connectors.md)

---

## Benchmark

66 offline regression tasks covering genomics, proteins, papers, materials, and edge cases:

```bash
vsa benchmark
```

Measures source recall/precision, citation integrity, evidence validity, review boundaries, contradiction detection, and bundle reproducibility. See [docs/benchmark.md](docs/benchmark.md).

---

## Repository layout

```
verified-science-agent/
├── src/vsa/            CLI, pipeline, connectors, validation, API, decision-time
├── schemas/            Public JSON Schema mirrors (byte-identical to src/vsa/schemas/)
├── benchmarks/         66 tasks + holdout/dev fixtures
├── examples/           Input files, good/bad reports, decision_time examples
├── docs/               Architecture, schema, connectors, API, decision-time
├── ui/                 Streamlit inspector
├── scripts/            Acceptance / CI helpers
└── .github/workflows/  CI and release pipelines
```

Architecture: [docs/architecture.md](docs/architecture.md)

---

## Development

```bash
pip install -e ".[dev,signing,api]"
pytest                 # offline by default (-m 'not live')
make demo
make decision-time     # decision-time tests + ruff + mypy (companion modules)
```

---

## Upstream integration notes

These are explicit out-of-band dependencies, not incomplete local features:

1. **PCS** — VSA emits PCS-shaped portable refs from existing digests; official PCS schema ID/digest registry pins remain upstream.
2. **AKTA** — VSA exports `AktaActionContext` with `authorization=none`; AKTA owns admissibility/authorization.
3. **Signing trust** — optional Ed25519 signatures are self-attesting via the embedded public key; pin organizational trust with `--trusted-key` / `--trusted-key-file`.

---

## Safety notice

Research infrastructure only. Not a medical device, clinical decision system, or diagnostic platform.

> Research infrastructure output. Not for diagnosis, treatment, or clinical decision-making without qualified expert review.

Human expert review is required before any clinical use. VSA does not authorize, execute, grant, or certify scientific correctness.

---

## License

MIT License — see [LICENSE](LICENSE).
