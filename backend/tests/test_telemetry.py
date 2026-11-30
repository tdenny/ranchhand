import base64
import os

import boto3
import pytest
from helpers import api_event
from moto import mock_aws
from opentelemetry.sdk.trace import TracerProvider

from ranchhand import telemetry

TOKEN_VALUE = "glc_secret"
OTEL_ENV = {
    "OTEL_EXPORTER_OTLP_ENDPOINT": "https://otlp.example/otlp",
    "GRAFANA_INSTANCE_ID": "12345",
}


@pytest.fixture
def telemetry_env(monkeypatch):
    """Telemetry env vars plus a mocked SSM parameter holding the token."""
    monkeypatch.setenv("AWS_DEFAULT_REGION", "us-east-2")
    monkeypatch.setenv("AWS_ACCESS_KEY_ID", "test")
    monkeypatch.setenv("AWS_SECRET_ACCESS_KEY", "test")
    monkeypatch.delenv("OTEL_EXPORTER_OTLP_HEADERS", raising=False)
    for name, value in OTEL_ENV.items():
        monkeypatch.setenv(name, value)
    with mock_aws():
        ssm = boto3.client("ssm")
        ssm.put_parameter(Name="/ranchhand/grafana-otlp-token", Type="SecureString", Value=TOKEN_VALUE)
        arn = ssm.get_parameter(Name="/ranchhand/grafana-otlp-token")["Parameter"]["ARN"]
        monkeypatch.setenv("GRAFANA_TOKEN_SSM_ARN", arn)
        yield


def test_disabled_without_env(monkeypatch):
    for name in (*OTEL_ENV, "GRAFANA_TOKEN_SSM_ARN"):
        monkeypatch.delenv(name, raising=False)

    assert telemetry.setup() is None

    def handler(event, context):
        return {}

    assert telemetry.traced(handler) is handler


def test_setup_builds_auth_header_from_ssm(telemetry_env):
    provider = telemetry.setup()
    try:
        assert isinstance(provider, TracerProvider)
        expected = base64.b64encode(f"12345:{TOKEN_VALUE}".encode()).decode()
        assert os.environ["OTEL_EXPORTER_OTLP_HEADERS"] == f"Authorization=Basic {expected}"
    finally:
        provider.shutdown()


def test_setup_failure_disables_tracing(telemetry_env, monkeypatch):
    monkeypatch.setenv("GRAFANA_TOKEN_SSM_ARN", "/ranchhand/missing")

    assert telemetry.setup() is None


def test_traced_wraps_handler_and_flushes(monkeypatch):
    from opentelemetry.sdk.trace.export import SimpleSpanProcessor
    from opentelemetry.sdk.trace.export.in_memory_span_exporter import InMemorySpanExporter

    exporter = InMemorySpanExporter()
    provider = TracerProvider()
    provider.add_span_processor(SimpleSpanProcessor(exporter))
    flushed = []
    monkeypatch.setattr(provider, "force_flush", lambda timeout: flushed.append(timeout) or True)
    monkeypatch.setattr(telemetry, "setup", lambda: provider)

    handler = telemetry.traced(lambda event, context: {"statusCode": 503})
    event = api_event("GET /animals/01ARZ3NDEKTSV4RRFFQ69G5FAV")

    assert handler(event, None) == {"statusCode": 503}

    (span,) = exporter.get_finished_spans()
    assert span.name == "GET /animals/{id}"
    assert span.attributes["http.response.status_code"] == 503
    assert not span.status.is_ok
    assert flushed == [telemetry.FLUSH_TIMEOUT_MS]


def test_traced_flushes_and_reraises_on_error(monkeypatch):
    provider = TracerProvider()
    flushed = []
    monkeypatch.setattr(provider, "force_flush", lambda timeout: flushed.append(timeout) or True)
    monkeypatch.setattr(telemetry, "setup", lambda: provider)

    def boom(event, context):
        raise RuntimeError("boom")

    with pytest.raises(RuntimeError):
        telemetry.traced(boom)(api_event("GET /animals"), None)

    assert flushed


def test_span_name_collapses_ids():
    assert telemetry.span_name("POST", "/animals/01ARZ3NDEKTSV4RRFFQ69G5FAV/events") == "POST /animals/{id}/events"
    assert telemetry.span_name("GET", "/animals") == "GET /animals"
