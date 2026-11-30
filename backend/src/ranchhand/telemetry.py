"""Optional OpenTelemetry tracing, exported to Grafana Cloud over OTLP/HTTP.

Enabled only when OTEL_EXPORTER_OTLP_ENDPOINT, GRAFANA_INSTANCE_ID and
GRAFANA_TOKEN_SSM_ARN are all set; otherwise ``traced`` returns the handler
untouched and the OpenTelemetry packages are never imported. Telemetry must
never break the API, so setup failures are logged and tracing is skipped, and
flush failures are swallowed. """

import base64
import functools
import logging
import os
import re

import boto3

logger = logging.getLogger(__name__)

FLUSH_TIMEOUT_MS = 3000
ULID_SEGMENT = re.compile(r"/[0-9A-HJKMNP-TV-Z]{26}(?=/|$)")


REQUIRED_ENV = ("OTEL_EXPORTER_OTLP_ENDPOINT", "GRAFANA_INSTANCE_ID", "GRAFANA_TOKEN_SSM_ARN")


def _enabled() -> bool:
    return all(os.environ.get(name) for name in REQUIRED_ENV)


def _set_auth_header() -> None:
    """Build the OTLP Authorization header from the instance ID and the token held in SSM."""
    response = boto3.client("ssm").get_parameter(Name=os.environ["GRAFANA_TOKEN_SSM_ARN"], WithDecryption=True)
    token = response["Parameter"]["Value"]
    credentials = base64.b64encode(f"{os.environ['GRAFANA_INSTANCE_ID']}:{token}".encode()).decode()
    os.environ["OTEL_EXPORTER_OTLP_HEADERS"] = f"Authorization=Basic {credentials}"


def setup():
    """Return a configured TracerProvider, or None when telemetry is disabled or setup fails."""
    if not _enabled():
        return None

    try:
        # Fetch the token before instrumenting botocore so this call isn't traced.
        _set_auth_header()

        from opentelemetry.exporter.otlp.proto.http.trace_exporter import OTLPSpanExporter
        from opentelemetry.instrumentation.botocore import BotocoreInstrumentor
        from opentelemetry.sdk.resources import Resource
        from opentelemetry.sdk.trace import TracerProvider
        from opentelemetry.sdk.trace.export import BatchSpanProcessor

        provider = TracerProvider(resource=Resource.create())
        provider.add_span_processor(BatchSpanProcessor(OTLPSpanExporter()))
        BotocoreInstrumentor().instrument(tracer_provider=provider)
        return provider
    except Exception:
        logger.exception("Telemetry setup failed; continuing without tracing")
        return None


def span_name(method: str, path: str) -> str:
    """Name a request span by method and path, with animal ids collapsed to keep names low-cardinality."""
    return f"{method} {ULID_SEGMENT.sub('/{id}', path)}"


def traced(handler):
    """Wrap a Lambda handler in a server span that is flushed before the invocation returns.

    Lambda freezes the process once the handler returns, so spans are flushed explicitly
    rather than left to the batch processor's timer.
    """
    provider = setup()
    if provider is None:
        return handler

    from opentelemetry.trace import SpanKind, StatusCode

    tracer = provider.get_tracer("ranchhand")

    @functools.wraps(handler)
    def wrapper(event, context):
        http = event.get("requestContext", {}).get("http", {})
        method, path = http.get("method", ""), event.get("rawPath", "")
        try:
            with tracer.start_as_current_span(
                span_name(method, path),
                kind=SpanKind.SERVER,
                attributes={"http.request.method": method, "url.path": path},
            ) as span:
                response = handler(event, context)
                status = response.get("statusCode") if isinstance(response, dict) else None
                if status is not None:
                    span.set_attribute("http.response.status_code", status)
                    if status >= 500:
                        span.set_status(StatusCode.ERROR)
                return response
        finally:
            try:
                provider.force_flush(FLUSH_TIMEOUT_MS)
            except Exception:
                logger.exception("Telemetry flush failed")

    return wrapper
