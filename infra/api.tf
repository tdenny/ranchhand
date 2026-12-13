module "api" {
  source = "./modules/api"
}

moved {
  from = aws_dynamodb_table.herd
  to   = module.api.aws_dynamodb_table.herd
}
