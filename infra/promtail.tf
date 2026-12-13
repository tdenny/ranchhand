# Ships CloudWatch logs to Grafana Cloud Loki with Grafana's lambda-promtail.

locals {
  loki_enabled = var.grafana_loki_endpoint != "" && var.grafana_loki_user != ""
}

data "aws_iam_policy_document" "lambda_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_cloudwatch_log_group" "promtail" {
  count = local.loki_enabled ? 1 : 0

  name              = "/aws/lambda/ranchhand-promtail"
  retention_in_days = 14
}

data "aws_iam_policy_document" "promtail" {
  count = local.loki_enabled ? 1 : 0

  statement {
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.promtail[0].arn}:*"]
  }

  # lambda-promtail resolves an SSM ARN in PASSWORD itself at cold start.
  statement {
    actions   = ["ssm:GetParameter"]
    resources = [aws_ssm_parameter.grafana_loki_token.arn]
  }
}

resource "aws_iam_role" "promtail" {
  count = local.loki_enabled ? 1 : 0

  name               = "ranchhand-promtail"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume.json
}

resource "aws_iam_role_policy" "promtail" {
  count = local.loki_enabled ? 1 : 0

  name   = "ranchhand-promtail"
  role   = aws_iam_role.promtail[0].id
  policy = data.aws_iam_policy_document.promtail[0].json
}

resource "aws_lambda_function" "promtail" {
  count = local.loki_enabled ? 1 : 0

  function_name = "ranchhand-promtail"
  role          = aws_iam_role.promtail[0].arn
  runtime       = "provided.al2023"
  architectures = ["x86_64"]
  handler       = "bootstrap"
  memory_size   = 128
  timeout       = 60

  filename = "${path.module}/.build/lambda-promtail.zip"
  # try(): `terraform validate` (lint job) runs without the downloaded zip. At
  # plan time a missing zip still fails, because the provider can't read `filename`.
  source_code_hash = try(filebase64sha256("${path.module}/.build/lambda-promtail.zip"), null)

  environment {
    variables = {
      WRITE_ADDRESS = var.grafana_loki_endpoint
      USERNAME      = var.grafana_loki_user
      PASSWORD      = aws_ssm_parameter.grafana_loki_token.arn

      # Don't echo every forwarded line into the function's own log group.
      PRINT_LOG_LINE = "false"

      # Constant label on every entry; keep labels low-cardinality and parse
      # everything else out of the JSON at query time (| json).
      EXTRA_LABELS             = "service,ranchhand-api"
      OMIT_EXTRA_LABELS_PREFIX = "true"

      # Labels starting with "__" are internal, so promote the ones we want.
      RELABEL_CONFIGS = jsonencode([
        {
          source_labels = ["__aws_cloudwatch_log_group"]
          target_label  = "log_group"
        },
        {
          source_labels = ["__aws_cloudwatch_log_group"]
          regex         = "/aws/apigateway/.*"
          target_label  = "source"
          replacement   = "apigw"
        },
      ])
    }
  }

  depends_on = [aws_cloudwatch_log_group.promtail]
}

resource "aws_lambda_permission" "promtail_logs" {
  count = local.loki_enabled ? 1 : 0

  statement_id  = "AllowCloudWatchLogsInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.promtail[0].function_name
  principal     = "logs.${var.aws_region}.amazonaws.com"
}

resource "aws_cloudwatch_log_subscription_filter" "api_gateway" {
  count = local.loki_enabled ? 1 : 0

  name            = "ranchhand-promtail"
  log_group_name  = aws_cloudwatch_log_group.api_gateway.name
  filter_pattern  = ""
  destination_arn = aws_lambda_function.promtail[0].arn

  depends_on = [aws_lambda_permission.promtail_logs]
}
