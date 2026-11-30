resource "aws_ssm_parameter" "grafana_otlp_token" {
  name  = "/ranchhand/grafana-otlp-token"
  type  = "SecureString"
  value = "placeholder-set-out-of-band"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "grafana_loki_token" {
  name  = "/ranchhand/grafana-loki-token"
  type  = "SecureString"
  value = "placeholder-set-out-of-band"

  lifecycle {
    ignore_changes = [value]
  }
}

locals {
  loki_enabled = var.grafana_loki_endpoint != "" && var.grafana_loki_user != ""
  otel_enabled = var.grafana_otlp_endpoint != "" && var.grafana_instance_id != ""

  otel_env = local.otel_enabled ? {
    OTEL_SERVICE_NAME           = "ranchhand-api"
    OTEL_EXPORTER_OTLP_ENDPOINT = var.grafana_otlp_endpoint
    OTEL_EXPORTER_OTLP_PROTOCOL = "http/protobuf"
    OTEL_PYTHON_LOG_CORRELATION = "true"
    GRAFANA_INSTANCE_ID         = var.grafana_instance_id
    GRAFANA_TOKEN_SSM_ARN       = aws_ssm_parameter.grafana_otlp_token.arn
  } : {}
}
