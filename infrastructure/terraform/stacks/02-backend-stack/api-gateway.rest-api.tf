resource "aws_api_gateway_rest_api" "marketplace" {
  name = "${local.resource_name_prefix}-rest-api"

  # O endpoint regional atende à SPA pela URL padrão do API Gateway.
  endpoint_configuration {
    types = ["REGIONAL"]
  }
}

resource "aws_api_gateway_authorizer" "marketplace" {
  name            = "${local.resource_name_prefix}-cognito"
  rest_api_id     = aws_api_gateway_rest_api.marketplace.id
  type            = "COGNITO_USER_POOLS"
  provider_arns   = [aws_cognito_user_pool.marketplace.arn]
  identity_source = "method.request.header.Authorization"
}
