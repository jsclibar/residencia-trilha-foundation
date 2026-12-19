locals {
  api_cors_resources = {
    products      = aws_api_gateway_resource.products.id
    product       = aws_api_gateway_resource.product.id
    orders        = aws_api_gateway_resource.orders.id
    seller_orders = aws_api_gateway_resource.seller_orders.id
  }

  api_cors_headers = {
    "Access-Control-Allow-Origin"  = var.allowed_origin
    "Access-Control-Allow-Headers" = "Content-Type,Authorization"
    "Access-Control-Allow-Methods" = "GET,POST,PUT,DELETE,OPTIONS"
  }
}

resource "aws_api_gateway_method" "preflight" {
  for_each = local.api_cors_resources

  rest_api_id   = aws_api_gateway_rest_api.marketplace.id
  resource_id   = each.value
  http_method   = "OPTIONS"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "preflight" {
  for_each = local.api_cors_resources

  rest_api_id          = aws_api_gateway_rest_api.marketplace.id
  resource_id          = aws_api_gateway_method.preflight[each.key].resource_id
  http_method          = aws_api_gateway_method.preflight[each.key].http_method
  type                 = "MOCK"
  passthrough_behavior = "NEVER"

  request_templates = {
    "application/json" = jsonencode({ statusCode = 200 })
  }
}

resource "aws_api_gateway_method_response" "preflight" {
  for_each = local.api_cors_resources

  rest_api_id = aws_api_gateway_rest_api.marketplace.id
  resource_id = aws_api_gateway_method.preflight[each.key].resource_id
  http_method = aws_api_gateway_method.preflight[each.key].http_method
  status_code = "200"

  response_parameters = {
    for header in keys(local.api_cors_headers) : "method.response.header.${header}" => true
  }
}

resource "aws_api_gateway_integration_response" "preflight" {
  for_each = local.api_cors_resources

  rest_api_id = aws_api_gateway_rest_api.marketplace.id
  resource_id = aws_api_gateway_integration.preflight[each.key].resource_id
  http_method = aws_api_gateway_integration.preflight[each.key].http_method
  status_code = aws_api_gateway_method_response.preflight[each.key].status_code

  response_parameters = {
    for header, value in local.api_cors_headers : "method.response.header.${header}" => "'${value}'"
  }
}

# No proxy, os handlers definem o CORS. Os erros gerados pelo gateway
# precisam trazer os mesmos cabeçalhos, inclusive nas falhas de autenticação.
resource "aws_api_gateway_gateway_response" "cors" {
  for_each = {
    client_error = "DEFAULT_4XX"
    server_error = "DEFAULT_5XX"
  }

  rest_api_id   = aws_api_gateway_rest_api.marketplace.id
  response_type = each.value

  response_templates = {
    "application/json" = "{\"message\":$context.error.messageString}"
  }

  response_parameters = {
    for header, value in local.api_cors_headers : "gatewayresponse.header.${header}" => "'${value}'"
  }
}
