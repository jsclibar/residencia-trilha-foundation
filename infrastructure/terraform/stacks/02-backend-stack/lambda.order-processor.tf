resource "aws_lambda_function" "order_processor" {
  function_name    = local.lambda_function_names.order_processor
  role             = aws_iam_role.runtime["order_processor"].arn
  runtime          = "nodejs24.x"
  handler          = "index.handler"
  architectures    = ["arm64"]
  memory_size      = 256
  timeout          = 15
  filename         = "${path.module}/dist/order-processor.zip"
  source_code_hash = filebase64sha256("${path.module}/dist/order-processor.zip")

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
      DATA_SOURCE            = local.data_source
      MARKETPLACE_TABLE_NAME = aws_dynamodb_table.marketplace.name
    }, local.database_environment)
  }

  depends_on = [aws_iam_role_policy.order_processor, aws_iam_role_policy.database]
}
