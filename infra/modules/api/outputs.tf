output "function_name" {
  description = "Name of the API Lambda function."
  value       = aws_lambda_function.api.function_name
}

output "invoke_arn" {
  description = "ARN API Gateway uses to invoke the API Lambda function."
  value       = aws_lambda_function.api.invoke_arn
}
