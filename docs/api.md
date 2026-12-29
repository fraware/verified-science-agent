# REST API

Requires: `pip install verified-science-agent[api]`

## Start server

```bash
vsa serve --host 127.0.0.1 --port 8000
```

OpenAPI docs: http://127.0.0.1:8000/docs

## Environment

| Variable | Purpose |
|----------|---------|
| `VSA_API_KEY` | Require `X-API-Key` or `Authorization: Bearer` on non-public routes |
| `VSA_API_DETERMINISTIC=1` | Force `claim_mode=rule` and `audit_mode=rule` on build/audit/export |
| `VSA_API_RATE_LIMIT=120` | Enable in-memory rate limiting (requests per 60s per client IP) |
| `VSA_OTEL_ENABLED=1` | OpenTelemetry spans (requires `[otel]` extra) |

Public routes (no API key): `/health`, `/v1/version`, `/docs`, `/openapi.json`, `/redoc`.

## Authentication

When `VSA_API_KEY` is set:

```bash
curl -H "X-API-Key: your-secret" http://127.0.0.1:8000/v1/validate \
  -H "Content-Type: application/json" \
  -d '{"report": {...}}'
```

Missing or invalid keys return HTTP 401 with code `UNAUTHORIZED`.

## Error format

```json
{
  "error": {
    "code": "MISSING_INPUT",
    "message": "question or input required"
  }
}
```

Codes: `MISSING_INPUT`, `VALIDATION_ERROR`, `RATE_LIMITED`, `UNAUTHORIZED`, `HTTP_ERROR`.

## Endpoints

| Method | Path | Description |
|--------|------|-------------|
| GET | `/health` | Liveness + version |
| GET | `/v1/version` | Package version |
| POST | `/v1/retrieve` | Retrieve evidence for a question |
| POST | `/v1/build` | Build ScientificReport (JSON body) |
| POST | `/v1/validate` | Validate report JSON |
| POST | `/v1/audit` | Rule or hybrid audit |
| POST | `/v1/hash` | Provenance hash chain |
| POST | `/v1/render` | Render markdown/html/json/pdf |
| POST | `/v1/attest` | SLSA/in-toto statement (`subject_name: report.json`) |
| POST | `/v1/export` | Export artifact bundle (temp dir paths returned) |
| POST | `/v1/decision-time/snapshot` | Freeze the supplied evidence at a cutoff |
| POST | `/v1/decision-time/verify` | Check the supplied bundle and optional signature |
| POST | `/v1/decision-time/export-akta` | Verify and export evidence with authorization fixed to none |
| POST | `/v1/review/start` | Begin human review session |
| POST | `/v1/review/approve-claim` | Approve claim IDs |
| POST | `/v1/review/verify` | Verify review chain hashes |

Report endpoints accept flexible JSON bodies (`{"report": {...}}` or the report object directly) so nested evidence structures are not rejected by strict schema validation at the HTTP layer.

## Example: build

```bash
curl -s http://127.0.0.1:8000/v1/build \
  -H "Content-Type: application/json" \
  -d '{"question":"BRCA1 c.68_69del","claim_mode":"rule","deterministic":true}'
```

## CLI parity

Review workflow:

```bash
vsa review start reports/brca1_report.json --reviewer reviewer@example.com
vsa review approve-claim reports/brca1_report.json --reviewer reviewer@example.com --claim C001 --out reviewed.json
vsa verify-review reviewed.json
vsa validate reviewed.json
```

Attestation and bundle verification:

```bash
vsa attest reports/brca1_report.json --out reports/attestation.json --subject-name report.json
vsa verify-attestation reports/brca1_report.json reports/attestation.json --subject-name report.json
vsa verify-bundle reports/bundle
```

Legacy review flags:

```bash
vsa review reports/brca1_report.json --reviewer reviewer@example.com --approve C001 --out reviewed.json
```

## Decision-time companions

These three routes are available from the source checkout after v0.8.1. Install with `python -m pip install -e ".[api,signing]"`. Run the following in the repository root with the server running locally. This example assumes API key authentication is disabled. For protected deployments add the key header from the authentication section.

```sh
set -eu
base=http://127.0.0.1:8000/v1/decision-time
work=$(mktemp -d)
python -c 'import json; print(json.dumps(dict(report=json.load(open("examples/decision_time/source_report.json")),cutoff="2024-01-01T00:00:00Z")))' > "$work/request.json"
curl -fsS -H 'Content-Type: application/json' --data-binary @"$work/request.json" "$base/snapshot" > "$work/snapshot.json"
curl -fsS -H 'Content-Type: application/json' --data-binary @"$work/snapshot.json" "$base/verify"
curl -fsS -H 'Content-Type: application/json' --data-binary @"$work/snapshot.json" "$base/export-akta"
```

Snapshot returns a JSON object with a single `bundle` field. Pass this object to the other two routes. Both accept optional `require_signature` and `trusted_key` fields. A base64 public key supplied out of band implies a required matching signature. The API accepts no key paths and never signs.

Check `passed` in the verification response even after HTTP 200. Verification issues appear under `checks` and `errors`. Invalid requests and refused exports return HTTP 422. Export repeats verification on the submitted bundle. It returns evidence with `authorization=none` and confers no rights to act. No tool execution or live retrieval occurs. Comparison of two cutoffs, signing and outcome linking remain available through the [CLI](decision-time-quickstart.md).
