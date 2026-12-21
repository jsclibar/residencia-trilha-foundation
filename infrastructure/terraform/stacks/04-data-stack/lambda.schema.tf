locals {
  schema_package = abspath(var.schema_package_path)
}

resource "aws_lambda_function" "schema" {
  function_name    = "residencia-f07-marketplace-schema"
  role             = aws_iam_role.schema.arn
  runtime          = "nodejs24.x"
  handler          = "index.handler"
  architectures    = ["arm64"]
  memory_size      = 256
  timeout          = 60
  filename         = local.schema_package
  source_code_hash = filebase64sha256(local.schema_package)

  vpc_config {
    subnet_ids         = var.network.subnets
    security_group_ids = [var.network.security_group_ids.lambda]
  }

  environment {
    variables = {
      DB_HOST       = aws_db_proxy.marketplace.endpoint
      DB_NAME       = aws_db_instance.marketplace.db_name
      DB_SECRET_ARN = local.secret_arn
    }
  }

  depends_on = [
    aws_db_proxy_target.marketplace,
    aws_iam_role_policy.schema,
  ]
}
