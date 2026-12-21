resource "aws_lambda_function" "order_api" {
  function_name = local.lambda_function_names.order_api
  role          = aws_iam_role.runtime["order_api"].arn

  # O .NET 8 está descontinuado no Lambda e foi mantido para reproduzir a Sprint 2.
  runtime          = "dotnet8"
  handler          = "Residencia.Foundation.Orders::Residencia.Foundation.Orders.Function::FunctionHandler"
  architectures    = ["arm64"]
  memory_size      = 256
  timeout          = 15
  filename         = "${path.module}/dist/order-api.zip"
  source_code_hash = filebase64sha256("${path.module}/dist/order-api.zip")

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
      ORDER_QUEUE_URL        = aws_sqs_queue.order_events.url
      ALLOWED_ORIGIN         = var.allowed_origin
    }, local.database_environment)
  }

  depends_on = [aws_iam_role_policy.order_api, aws_iam_role_policy.database]
}
