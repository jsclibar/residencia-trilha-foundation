resource "aws_lambda_function" "catalog_api" {
  function_name    = local.lambda_function_names.catalog_api
  role             = aws_iam_role.runtime["catalog_api"].arn
  runtime          = "nodejs24.x"
  handler          = "index.handler"
  architectures    = ["arm64"]
  memory_size      = 256
  timeout          = 15
  filename         = "${path.module}/dist/catalog-api.zip"
  source_code_hash = filebase64sha256("${path.module}/dist/catalog-api.zip")

  tracing_config {
    mode = "Active"
  }

  dynamic "vpc_config" {
    for_each = local.lambda_network == null ? [] : [local.lambda_network]
    content {
      subnet_ids         = vpc_config.value.subnets
      security_group_ids = [vpc_config.value.sg]
    }
  }

  environment {
    variables = merge({
      DATA_SOURCE              = local.data_source
      MARKETPLACE_TABLE_NAME   = aws_dynamodb_table.marketplace.name
      PRODUCT_IMAGES_BUCKET    = aws_s3_bucket.images.bucket
      UPLOAD_URL_TTL_SECONDS   = "900"
      DOWNLOAD_URL_TTL_SECONDS = "3600"
      ALLOWED_ORIGIN           = var.allowed_origin
    }, local.database_environment)
  }

  depends_on = [aws_iam_role_policy.catalog_api, aws_iam_role_policy.database]
}
