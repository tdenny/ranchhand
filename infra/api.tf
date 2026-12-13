module "api" {
  source = "./modules/api"

  lambda_zip_path       = "${path.module}/.build/api.zip"
  cors_allow_origin     = local.frontend_origin
  grafana_otlp_endpoint = var.grafana_otlp_endpoint
  grafana_instance_id   = var.grafana_instance_id
}
