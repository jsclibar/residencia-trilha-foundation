output "lab" {
  value = {
    ApiUrl                     = "https://${aws_api_gateway_rest_api.api.id}.execute-api.${var.region}.amazonaws.com/prod"
    UserPoolId                 = aws_cognito_user_pool.users.id
    UserPoolClientId           = aws_cognito_user_pool_client.web.id
    MarketplaceTableName       = aws_dynamodb_table.table.name
    ProductImagesBucketName    = aws_s3_bucket.images.id
    OrderQueueUrl              = aws_sqs_queue.orders.url
    DLQ                        = aws_sqs_queue.dlq.url
    CatalogFunctionName        = aws_lambda_function.fn["catalog"].function_name
    OrderApiFunctionName       = aws_lambda_function.fn["orders"].function_name
    OrderProcessorFunctionName = aws_lambda_function.fn["processor"].function_name
    function_arns              = [for fn in aws_lambda_function.fn : fn.arn]
  }
}
