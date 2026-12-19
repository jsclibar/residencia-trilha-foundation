resource "aws_lambda_permission" "api_gateway" {
  for_each = local.api_routes

  statement_id  = "api_gateway_${each.key}"
  action        = "lambda:InvokeFunction"
  function_name = local.api_lambda_functions[each.value.lambda].function_name
  principal     = "apigateway.amazonaws.com"

  # O ARN da requisição tem o ID real do produto no lugar do parâmetro {id}.
  source_arn = "${aws_api_gateway_rest_api.marketplace.execution_arn}/${local.api_stage_name}/${each.value.http_method}${replace(each.value.path, "{id}", "*")}"
}
