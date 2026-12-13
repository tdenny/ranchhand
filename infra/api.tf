data "archive_file" "api" {
  type        = "zip"
  source_dir  = "${path.module}/.build/package"
  output_path = "${path.module}/.build/api.zip"
  excludes    = ["**/__pycache__/**"]
}

module "api" {
  source = "./modules/api"

  lambda_zip_path       = data.archive_file.api.output_path
  cors_allow_origin     = local.frontend_origin
  grafana_otlp_endpoint = var.grafana_otlp_endpoint
  grafana_instance_id   = var.grafana_instance_id
}
