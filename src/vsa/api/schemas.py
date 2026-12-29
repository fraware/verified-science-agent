"""Pydantic request/response models for the REST API."""

from __future__ import annotations

from typing import Any, Literal

from pydantic import BaseModel, Field, StrictBool


class ErrorDetail(BaseModel):
    code: str
    message: str


class ErrorResponse(BaseModel):
    error: ErrorDetail


class HealthResponse(BaseModel):
    status: str = Field(examples=["ok"])
    version: str


class VersionResponse(BaseModel):
    version: str


class RetrieveRequest(BaseModel):
    question: str = Field(examples=["BRCA1 c.68_69del"])
    cache_dir: str = ".vsa_cache"


class BuildRequest(BaseModel):
    input: dict[str, Any] | None = None
    question: str | None = None
    subject: dict[str, Any] | None = None
    evidence: list[dict[str, Any]] | None = None
    claim_mode: str = "rule"
    cache_dir: str = ".vsa_cache"
    deterministic: bool = False


class ReportRequest(BaseModel):
    report: dict[str, Any]


class AuditRequest(BaseModel):
    report: dict[str, Any]
    audit_mode: str = "rule"
    deterministic: bool = False


class RenderRequest(BaseModel):
    report: dict[str, Any]
    format: str = "markdown"


class ExportRequest(BaseModel):
    report: dict[str, Any]
    audit_mode: str = "rule"
    deterministic: bool = False


class ValidationCheck(BaseModel):
    name: str
    status: str
    message: str


class ValidateResponse(BaseModel):
    passed: bool
    status: str
    checks: list[ValidationCheck]


class RenderResponse(BaseModel):
    format: str
    content: str | None = None
    content_b64: str | None = None


class SnapshotRequest(BaseModel, extra="forbid"):
    """Build an unsigned evidence snapshot from supplied records only."""

    report: dict[str, Any] = Field(
        description="Evidence-bearing source report",
        examples=[
            {
                "evidence": [
                    {
                        "evidence_id": "E001",
                        "retrieved_at": "2023-01-15T00:00:00Z",
                        "raw_record_hash": "a" * 64,
                    }
                ]
            }
        ],
    )
    cutoff: str = Field(description="Inclusive ISO 8601 cutoff", examples=["2024-01-01T00:00:00Z"])
    mode: Literal["retrospective", "shadow", "read_only"] = "retrospective"


class BundleRequest(BaseModel, extra="forbid"):
    """Supply a complete snapshot. Pinning a public key implies a required signature."""

    bundle: dict[str, Any] = Field(description="The bundle returned by snapshot")
    require_signature: StrictBool = False
    trusted_key: str | None = Field(
        default=None, description="Optional base64 Ed25519 public key, never a path"
    )


class SnapshotResponse(BaseModel):
    bundle: dict[str, Any] = Field(
        description="DecisionTimeEvidenceBundle including the cutoff and digests"
    )


class VerificationResponse(BaseModel):
    passed: bool
    status: str
    checks: list[dict[str, str]]
    errors: list[str]


class ContextResponse(BaseModel, extra="allow"):
    """AKTA evidence context. No execution rights are issued."""

    authorization: Literal["none"]
    context_id: str
