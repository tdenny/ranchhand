output "table_name" {
  description = "Name of the herd table."
  value       = aws_dynamodb_table.herd.name
}

output "table_arn" {
  description = "ARN of the herd table."
  value       = aws_dynamodb_table.herd.arn
}
