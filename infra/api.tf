data "archive_file" "api" {
  type        = "zip"
  source_dir  = "${path.module}/.build/package"
  output_path = "${path.module}/.build/api.zip"
  excludes    = ["**/__pycache__/**"]
}

module "api" {
  source = "./modules/api"

  lambda_zip_path       = data.archive_file.api.output_path
  lambda_zip_hash       = data.archive_file.api.output_base64sha256
  cors_allow_origin     = local.frontend_origin
  grafana_otlp_endpoint = var.grafana_otlp_endpoint
  grafana_instance_id   = var.grafana_instance_id
}

moved {
  from = aws_dynamodb_table.herd
  to   = module.api.aws_dynamodb_table.herd
}

moved {
  from = random_password.api_token
  to   = module.api.random_password.api_token
}

moved {
  from = aws_cloudwatch_log_group.api
  to   = module.api.aws_cloudwatch_log_group.api
}

moved {
  from = aws_lambda_function.api
  to   = module.api.aws_lambda_function.api
}

moved {
  from = aws_iam_role.api
  to   = module.api.aws_iam_role.api
}

moved {
  from = aws_iam_role_policy.api
  to   = module.api.aws_iam_role_policy.api
}

moved {
  from = aws_ssm_parameter.grafana_otlp_token
  to   = module.api.aws_ssm_parameter.grafana_otlp_token
}

moved {
  from = aws_cloudwatch_log_group.api_gateway
  to   = module.api.aws_cloudwatch_log_group.api_gateway
}

moved {
  from = aws_apigatewayv2_api.api
  to   = module.api.aws_apigatewayv2_api.api
}

moved {
  from = aws_apigatewayv2_integration.api
  to   = module.api.aws_apigatewayv2_integration.api
}

moved {
  from = aws_apigatewayv2_route.default
  to   = module.api.aws_apigatewayv2_route.default
}

moved {
  from = aws_apigatewayv2_stage.default
  to   = module.api.aws_apigatewayv2_stage.default
}

moved {
  from = aws_lambda_permission.api_gateway
  to   = module.api.aws_lambda_permission.api_gateway
}
