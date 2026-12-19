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

  environment {
    variables = {
      DATA_SOURCE              = "dynamodb"
      MARKETPLACE_TABLE_NAME   = aws_dynamodb_table.marketplace.name
      PRODUCT_IMAGES_BUCKET    = aws_s3_bucket.images.bucket
      UPLOAD_URL_TTL_SECONDS   = "900"
      DOWNLOAD_URL_TTL_SECONDS = "3600"
      ALLOWED_ORIGIN           = var.allowed_origin
    }
  }

  depends_on = [aws_iam_role_policy.catalog_api]
}
