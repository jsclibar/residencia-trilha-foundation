locals {
  resource_name_prefix = "residencia-f06"
  api_stage_name       = "prod"
}

locals {
  data_source = var.backend_database == null ? "dynamodb" : "rds"
  lambda_network = var.backend_database == null ? var.lambda_network : {
    subnets = var.backend_database.subnets
    sg      = var.backend_database.sg
  }
  database_environment = var.backend_database == null ? {} : {
    DB_HOST       = var.backend_database.host
    DB_PORT       = "5432"
    DB_NAME       = var.backend_database.name
    DB_SECRET_ARN = var.backend_database.secret_arn
    DB_SSL        = "true"
  }
}
