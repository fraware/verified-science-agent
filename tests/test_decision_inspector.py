"""Parity of the offline inspector with the CLI library and published API examples."""

import base64
import json
from pathlib import Path

import pytest

from vsa.decision_time.inspector import export_context, freeze, inspect_bundle
from vsa.decision_time.snapshot import build_decision_time_bundle
from vsa.export.akta import build_akta_action_context

EXAMPLES = Path(__file__).resolve().parents[1] / "examples" / "decision_time"
URL = "/v1/decision-time/"
CUTOFF = "2024-01-01T00:00:00Z"


def example(name):
    return json.loads((EXAMPLES / f"{name}.json").read_bytes())


@pytest.fixture
def client():
    pytest.importorskip("fastapi")
    from fastapi.testclient import TestClient

    from vsa.api.app import create_app

    return TestClient(create_app())


@pytest.mark.parametrize("mode", ["retrospective", "read_only", "shadow"])
def test_snapshot_parity(mode):
    source = example("source_report")
    bundle = freeze(source, CUTOFF, mode)
    assert bundle == build_decision_time_bundle(source, cutoff=CUTOFF, mode=mode)
    assert len(bundle["included_evidence"]) == len(bundle["excluded_post_cutoff"]) == 1
    assert export_context(bundle) == build_akta_action_context(bundle=bundle)


def test_published_requests(client):
    spec = client.get("/openapi.json").json()["paths"]
    for action in ["snapshot", "verify", "export-akta"]:
        path = URL + action
        op = spec[path]["post"]
        assert op["responses"]["200"]["content"]["application/json"]["schema"]["$ref"]
        for body in op["requestBody"]["content"]["application/json"]["schema"]["examples"]:
            response = client.post(path, json=body)
            assert response.status_code == 200
            if action == "snapshot":
                assert inspect_bundle(response.json()["bundle"]).passed
            elif action == "verify":
                assert response.json()["passed"]
            else:
                assert response.json()["authorization"] == "none"


def test_api_flow(client):
    body = dict(report=example("source_report"), cutoff=CUTOFF)
    payload = client.post(URL + "snapshot", json=body).json()
    assert payload["bundle"] == freeze(body["report"], CUTOFF, "retrospective")
    assert client.post(URL + "verify", json=payload).json()["passed"]
    assert client.post(URL + "export-akta", json=payload).json() == export_context(
        payload["bundle"]
    )
    for extra in [
        dict(require_signature=True),
        dict(trusted_key=base64.b64encode(bytes(32)).decode()),
    ]:
        signed = {**payload, **extra}
        assert not client.post(URL + "verify", json=signed).json()["passed"]
        assert client.post(URL + "export-akta", json=signed).status_code == 422
    payload["bundle"]["decision_time_cutoff"] = "2025-12-01T00:00:00Z"
    assert not client.post(URL + "verify", json=payload).json()["passed"]
    assert client.post(URL + "export-akta", json=payload).status_code == 422


def test_rejected_inputs(client):
    for body in [
        dict(report={}, cutoff=CUTOFF),
        dict(report={"evidence": [None]}, cutoff=CUTOFF),
        dict(report=example("source_report"), cutoff=""),
        dict(report=example("source_report"), cutoff=CUTOFF, execute=True),
        *[
            dict(report={"evidence": [], "nested": [{key: value}]}, cutoff=CUTOFF)
            for key, value in [
                ("grants", []),
                ("authorization", "execute"),
                ("execute_tools", True),
                ("issues_grants", True),
            ]
        ],
    ]:
        response = client.post(URL + "snapshot", json=body)
        assert response.status_code == 422 and response.json()["error"]["code"]
    bundle = example("invalid_post_cutoff_included")
    assert not client.post(URL + "verify", json={"bundle": bundle}).json()["passed"]
    for payload in [
        dict(bundle=bundle),
        dict(bundle={}, trusted_key=" "),
        dict(bundle={"schema_version": "1.0.0", "integrity": True}),
        dict(bundle={}, tool="run"),
    ]:
        result = client.post(URL + "export-akta", json=payload)
        assert result.status_code == 422 and result.json()["error"]["code"]


def test_middleware(monkeypatch):
    monkeypatch.setenv("VSA_API_KEY", "test-only")
    monkeypatch.setenv("VSA_API_RATE_LIMIT", "1")
    pytest.importorskip("fastapi")
    from fastapi.testclient import TestClient

    from vsa.api.app import create_app

    client = TestClient(create_app())
    assert client.post(URL + "verify", json={}).status_code == 401
    assert client.post(URL + "verify", json={}).status_code == 429


def test_inspector_drops_downloads_after_invalid_edit():
    testing = pytest.importorskip("streamlit.testing.v1")
    app = testing.AppTest.from_file(
        str(EXAMPLES.parents[1] / "ui" / "app.py"), default_timeout=30
    ).run()
    app.sidebar.radio[0].set_value("Decision-time evidence").run()
    assert not app.exception and len(app.get("download_button")) == 2
    app.checkbox[0].check().run()
    assert not app.exception and app.error and not app.get("download_button")
    app.checkbox[0].uncheck().run()
    app.text_input[0].set_value("not-a-date").run()
    assert not app.exception and app.error and not app.get("download_button")
