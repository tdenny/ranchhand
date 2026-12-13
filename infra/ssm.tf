resource "aws_ssm_parameter" "grafana_loki_token" {
  name  = "/ranchhand/grafana-loki-token"
  type  = "SecureString"
  value = "placeholder-set-out-of-band"

  lifecycle {
    ignore_changes = [value]
  }
}
