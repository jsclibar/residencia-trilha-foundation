locals {
  p = var.prefix
  paths = {
    "/products"      = ["get", "post"]
    "/products/{id}" = ["put", "delete"]
    "/orders"        = ["post", "get"]
    "/seller/orders" = ["get"]
  }
  functions = {
    catalog   = { zip = "01-catalog-backend-api-lambda/catalog-backend-api-lambda.zip", env = { PRODUCT_IMAGES_BUCKET = aws_s3_bucket.images.id, UPLOAD_URL_TTL_SECONDS = "900", DOWNLOAD_URL_TTL_SECONDS = "3600", ALLOWED_ORIGIN = var.origin } }
    orders    = { zip = "02-order-backend-api-lambda/order-backend-api-lambda.zip", env = { ORDER_QUEUE_URL = aws_sqs_queue.orders.url, ALLOWED_ORIGIN = var.origin } }
    processor = { zip = "03-order-processor-lambda/order-processor-lambda.zip", env = {} }
  }
}

resource "aws_cloudwatch_log_group" "fn" {
  for_each          = local.functions
  name              = "/aws/lambda/${local.p}-${each.key}"
  retention_in_days = 1
}

resource "aws_lambda_function" "fn" {
  for_each         = local.functions
  function_name    = "${local.p}-${each.key}"
  role             = aws_iam_role.fn[each.key].arn
  runtime          = each.key == "orders" ? "dotnet8" : "nodejs24.x"
  handler          = each.key == "orders" ? "Residencia.Foundation.Orders::Residencia.Foundation.Orders.Function::FunctionHandler" : "index.handler"
  architectures    = ["arm64"]
  timeout          = 15
  memory_size      = 256
  filename         = "${path.module}/../../../../backend/lambdas/${each.value.zip}"
  source_code_hash = filebase64sha256("${path.module}/../../../../backend/lambdas/${each.value.zip}")
  tracing_config { mode = "Active" }
  depends_on = [aws_iam_role_policy.fn, aws_cloudwatch_log_group.fn]
  dynamic "vpc_config" {
    for_each = var.database[*]
    content {
      subnet_ids         = vpc_config.value.subnets
      security_group_ids = [vpc_config.value.sg]
    }
  }

  environment {
    variables = merge(each.value.env, { MARKETPLACE_TABLE_NAME = aws_dynamodb_table.table.name }, {
      DATA_SOURCE = var.data_source
      }, var.database == null ? {} : {
      DB_HOST       = var.database.host
      DB_PORT       = "5432"
      DB_NAME       = "marketplace"
      DB_SECRET_ARN = var.database.secret_arn
      DB_SSL        = "true"
    })
  }
}
resource "aws_lambda_event_source_mapping" "orders" {
  event_source_arn        = aws_sqs_queue.orders.arn
  function_name           = aws_lambda_function.fn["processor"].arn
  batch_size              = 10
  function_response_types = ["ReportBatchItemFailures"]
}

resource "aws_lambda_permission" "api" {
  for_each      = toset(["catalog", "orders"])
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.fn[each.key].function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.api.execution_arn}/*/*/*"
}
