variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-2"
}

variable "github_repository" {
  description = "GitHub repository (owner/name) whose workflows may assume the CI roles."
  type        = string
}

variable "github_owner_id" {
  description = "Numeric ID of the GitHub user or organization that owns the repository."
  type        = string
}

variable "github_repository_id" {
  description = "Numeric ID of the GitHub repository."
  type        = string
}

variable "tf_state_bucket" {
  description = "Name of the S3 bucket holding Terraform state."
  type        = string
}

variable "grafana_otlp_endpoint" {
  description = "Grafana Cloud OTLP gateway URL (e.g. https://otlp-gateway-prod-us-east-0.grafana.net/otlp). Leave empty to disable telemetry export."
  type        = string
  default     = ""
}

variable "grafana_loki_endpoint" {
  description = "Grafana Cloud Loki push URL (e.g. https://logs-prod-012.grafana.net/loki/api/v1/push). Leave empty to disable log shipping."
  type        = string
  default     = ""
}

variable "grafana_loki_user" {
  description = "Grafana Cloud Loki user ID (the numeric Logs username, not the stack instance ID), used as the basic-auth username."
  type        = string
  default     = ""
}

variable "grafana_instance_id" {
  description = "Grafana Cloud stack instance ID, used as the OTLP basic-auth username."
  type        = string
  default     = ""
}
