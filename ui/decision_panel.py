"""Offline inspection with no cached success state across input changes."""

import json
from pathlib import Path

import streamlit as st

from vsa.decision_time.inspector import export_context, freeze, inspect_bundle


def unique(items):
    result = dict(items)
    if len(result) != len(items):
        raise ValueError("Duplicate JSON field")
    return result


def download(label, data, name):
    st.download_button(label, json.dumps(data, indent=2), file_name=name, mime="application/json")


def render_panel():
    st.header("Decision-time evidence")
    st.caption(
        "Evidence only · authorization=none · No tools run and no grants are issued. Verification checks the bundle, not scientific correctness."
    )
    source = st.radio(
        "Input", ["Example report", "Report JSON", "Existing bundle"], horizontal=True
    )
    try:
        if source == "Example report":
            text = (
                Path(__file__).resolve().parents[1] / "examples/decision_time/source_report.json"
            ).read_text(encoding="utf-8")
        else:
            upload = st.file_uploader("Upload JSON", type=["json"], key=source + " upload")
            text = (
                upload.getvalue().decode("utf-8")
                if upload
                else st.text_area("Paste JSON", key=source + " text")
            )
            if not text.strip():
                return
        data = json.loads(text, object_pairs_hook=unique)
        if not isinstance(data, dict):
            raise ValueError("Expected a JSON object")
        if source != "Existing bundle":
            cutoff = st.text_input("Inclusive cutoff", "2024-01-01T00:00:00Z")
            mode = st.selectbox("Mode", ["retrospective", "shadow", "read_only"])
            bundle = freeze(data, cutoff, mode)
            st.caption("This snapshot is unsigned. Use the CLI to sign it.")
        else:
            bundle = data
        pin = (
            st.text_input(
                "Trusted public key (optional, base64)",
                help="An independently supplied key requires a matching signature.",
            ).strip()
            or None
        )
        signed = st.checkbox("Require a signature") or bool(pin)
        result = inspect_bundle(bundle, pin, signed)
        if not result.passed:
            st.error("Verification failed. Export is disabled.")
            st.json(result.to_dict())
            return
        st.success(
            f"Verified · {len(bundle['included_evidence'])} included · {len(bundle['excluded_post_cutoff'])} excluded"
        )
        if not pin:
            st.caption("No independent key pinned. Signer identity has not been established.")
        with st.expander("Verification checks"):
            st.json(result.to_dict())
        with st.expander("Frozen bundle"):
            st.json(bundle)
        download("Download bundle", bundle, "bundle.json")
        context = export_context(bundle, pin, signed)
        with st.expander("AKTA evidence context"):
            st.json(context)
        download("Download AKTA context", context, "akta-context.json")
    except (
        ValueError,
        TypeError,
        KeyError,
        AttributeError,
        IndexError,
        OverflowError,
        RecursionError,
        OSError,
    ) as exc:
        st.error("Cannot process this input.")
        st.text(str(exc)[:1000])
