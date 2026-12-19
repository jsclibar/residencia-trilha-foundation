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

  environment {
    variables = {
      DATA_SOURCE            = "dynamodb"
      MARKETPLACE_TABLE_NAME = aws_dynamodb_table.marketplace.name
    }
  }

  depends_on = [aws_iam_role_policy.order_processor]
}
