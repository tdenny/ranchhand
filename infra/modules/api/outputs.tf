output "api_endpoint" {
  description = "Base URL of the API."
  value       = aws_apigatewayv2_api.api.api_endpoint
}

output "access_log_group_name" {
  description = "Name of the API Gateway access log group."
  value       = aws_cloudwatch_log_group.api_gateway.name
}
