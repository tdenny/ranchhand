resource "random_password" "api_token" {
  length  = 48
  special = false
}

resource "aws_cloudwatch_log_group" "api" {
  name              = "/aws/lambda/ranchhand-api"
  retention_in_days = 30
}

resource "aws_lambda_function" "api" {
  function_name = "ranchhand-api"
  role          = aws_iam_role.api.arn
  runtime       = "python3.13"
  architectures = ["arm64"]
  handler       = "ranchhand.handler.handler"
  memory_size   = 256
  timeout       = 10

  filename         = var.lambda_zip_path
  source_code_hash = filebase64sha256(var.lambda_zip_path)

  environment {
    variables = merge({
      TABLE_NAME = aws_dynamodb_table.herd.name
      LOG_LEVEL  = "INFO"
      API_TOKEN  = random_password.api_token.result

      CORS_ALLOW_ORIGIN = var.cors_allow_origin
    }, local.otel_env)
  }

  depends_on = [aws_cloudwatch_log_group.api]
}
