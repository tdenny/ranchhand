variable "lambda_zip_path" {
  description = "Path to the Lambda deployment package (zip). A change in its contents redeploys the function."
  type        = string
}

variable "cors_allow_origin" {
  description = "Origin allowed to call the API from a browser."
  type        = string
}

variable "grafana_otlp_endpoint" {
  description = "Grafana Cloud OTLP gateway URL. Leave empty to disable telemetry export."
  type        = string
  default     = ""
}

variable "grafana_instance_id" {
  description = "Grafana Cloud stack instance ID, used as the OTLP basic-auth username."
  type        = string
  default     = ""
}
