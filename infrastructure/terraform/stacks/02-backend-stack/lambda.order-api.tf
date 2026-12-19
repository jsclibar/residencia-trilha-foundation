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

  environment {
    variables = {
      DATA_SOURCE            = "dynamodb"
      MARKETPLACE_TABLE_NAME = aws_dynamodb_table.marketplace.name
      ORDER_QUEUE_URL        = aws_sqs_queue.order_events.url
      ALLOWED_ORIGIN         = var.allowed_origin
    }
  }

  depends_on = [aws_iam_role_policy.order_api]
}
