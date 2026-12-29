"""Read-only adapters shared by the API and Streamlit inspector."""

import math
from typing import Any

from vsa.decision_time.cutoff import parse_timestamp
from vsa.decision_time.signing import load_trusted_public_keys
from vsa.decision_time.snapshot import build_decision_time_bundle
from vsa.decision_time.verify import BundleVerifyResult, verify_decision_time_bundle
from vsa.export.akta import FORBIDDEN_AUTH_FIELDS, NON_CLAIMS, build_akta_action_context

Document = dict[str, Any]


def _check_data(value: Any, depth: int = 0) -> None:
    """Reject control fields even when nested in a source record."""
    if depth > 64:
        raise ValueError("JSON nesting exceeds 64 levels")
    if isinstance(value, dict):
        for key, item in value.items():
            name = key.strip().lower().replace("-", "_")
            if (
                name in FORBIDDEN_AUTH_FIELDS
                or name
                in {
                    "execute",
                    "execute_tool",
                    "tool_call",
                    "tool_calls",
                    "run_tool",
                    "execute_tools",
                    "tool_execution",
                    "issue_grant",
                }
                or (name == "authorization" and item != "none")
                or (name in NON_CLAIMS and item is not False)
            ):
                raise ValueError("Only evidence inputs are accepted. Authorization must be none.")
            _check_data(item, depth + 1)
    elif isinstance(value, list):
        for entry in value:
            _check_data(entry, depth + 1)
    elif isinstance(value, float) and not math.isfinite(value):
        raise ValueError("Expected finite JSON numbers")


def freeze(report: Document, cutoff: str, mode: str) -> Document:
    _check_data(report)
    if parse_timestamp(cutoff) is None:
        raise ValueError("Provide a cutoff timestamp")
    for field in ("evidence", "claims"):
        records = report.get(field, [] if field == "claims" else None)
        if not isinstance(records, list) or not all(isinstance(row, dict) for row in records):
            raise ValueError(f"{field} must be a list of records")
    bundle = build_decision_time_bundle(report, cutoff=cutoff, mode=mode)
    result = inspect_bundle(bundle)
    if not result.passed:
        raise ValueError("; ".join(result.errors) or "Snapshot verification failed")
    return bundle


def inspect_bundle(
    bundle: Document, trusted_key: str | None = None, require_signature: bool = False
) -> BundleVerifyResult:
    _check_data(bundle)
    keys = load_trusted_public_keys([trusted_key]) if trusted_key is not None else []
    if trusted_key is not None and not keys:
        raise ValueError("Empty trusted public key")
    return verify_decision_time_bundle(
        bundle,
        require_signature=require_signature or bool(keys),
        trusted_public_keys_b64=keys or None,
    )


def export_context(
    bundle: Document, trusted_key: str | None = None, require_signature: bool = False
) -> Document:
    """Always recheck the actual export input, including any requested trust pin."""
    result = inspect_bundle(bundle, trusted_key, require_signature)
    if not result.passed:
        raise ValueError("; ".join(result.errors) or "Bundle verification failed")
    return build_akta_action_context(bundle=bundle)
