"""Transport for the read-only evidence inspector."""

from collections.abc import Callable
from typing import Annotated, Any, TypeVar

from fastapi import APIRouter, Body, HTTPException

from vsa.api.schemas import (
    BundleRequest,
    ContextResponse,
    ErrorResponse,
    SnapshotRequest,
    SnapshotResponse,
    VerificationResponse,
)
from vsa.decision_time.inspector import export_context, freeze, inspect_bundle
from vsa.decision_time.snapshot import compute_bundle_hash

T = TypeVar("T")
router = APIRouter(
    prefix="/v1/decision-time",
    tags=["Decision-time evidence"],
    responses={422: {"model": ErrorResponse}},
)
# Derive a valid example with the same schema and hash code as the real endpoint.
EXAMPLE = {
    "report": {
        "evidence": [
            {
                "evidence_id": "E001",
                "retrieved_at": "2023-01-15T00:00:00Z",
                "raw_record_hash": "a" * 64,
            }
        ]
    },
    "cutoff": "2024-01-01T00:00:00Z",
    "mode": "retrospective",
}


def bundle_example():
    # OpenAPI omits optional nulls. Hash the exact object that readers will receive.
    bundle = freeze(**EXAMPLE)
    for section in (bundle, bundle["integrity"], bundle["producer"]):
        for key in list(section):
            if section[key] is None:
                del section[key]
    bundle["integrity"]["bundle_hash"] = compute_bundle_hash(bundle)
    return {"bundle": bundle}


BUNDLE = bundle_example()


def transform(fn: Callable[..., T], **kwargs: Any) -> T:
    try:
        return fn(**kwargs)
    except (
        ValueError,
        TypeError,
        KeyError,
        AttributeError,
        IndexError,
        OverflowError,
        RecursionError,
    ) as exc:
        message = str(exc) if isinstance(exc, ValueError) else "Malformed evidence or bundle"
        raise HTTPException(
            422, detail={"error": {"code": "INVALID_EVIDENCE", "message": message[:1000]}}
        ) from exc


@router.post("/snapshot", response_model=SnapshotResponse)
def snapshot(body: Annotated[SnapshotRequest, Body(examples=[EXAMPLE])]):
    """Freeze supplied records at the cutoff. No retrieval or signing."""
    return {"bundle": transform(freeze, report=body.report, cutoff=body.cutoff, mode=body.mode)}


@router.post("/verify", response_model=VerificationResponse)
def verify(body: Annotated[BundleRequest, Body(examples=[BUNDLE])]):
    """Return a verification report. Inspect passed even after HTTP success."""
    return transform(
        inspect_bundle,
        bundle=body.bundle,
        require_signature=body.require_signature,
        trusted_key=body.trusted_key,
    ).to_dict()


@router.post("/export-akta", response_model=ContextResponse)
def export(body: Annotated[BundleRequest, Body(examples=[BUNDLE])]):
    """Verify first, then export evidence with authorization fixed to none."""
    return transform(
        export_context,
        bundle=body.bundle,
        require_signature=body.require_signature,
        trusted_key=body.trusted_key,
    )
