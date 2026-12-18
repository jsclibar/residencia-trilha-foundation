resource "aws_api_gateway_rest_api" "api" {
  name = "${local.p}-api"
  endpoint_configuration { types = ["REGIONAL"] }
  body = jsonencode({
    swagger             = "2.0", info = { version = "1", title = "${local.p}-api" }
    securityDefinitions = { users = { type = "apiKey", name = "Authorization", in = "header", "x-amazon-apigateway-authtype" = "cognito_user_pools", "x-amazon-apigateway-authorizer" = { type = "cognito_user_pools", providerARNs = [aws_cognito_user_pool.users.arn] } } }
    paths = { for path, methods in local.paths : path => merge({ for method in methods : method => {
      security                          = [{ users = [] }]
      responses                         = { "200" = { description = "Success" } }
      "x-amazon-apigateway-integration" = { type = "aws_proxy", httpMethod = "POST", uri = aws_lambda_function.fn[startswith(path, "/products") ? "catalog" : "orders"].invoke_arn }
      } }, { options = {
      responses = { "200" = { description = "CORS", headers = { for k in ["Origin", "Methods", "Headers"] : "Access-Control-Allow-${k}" => { type = "string" } } } }
      "x-amazon-apigateway-integration" = { type = "mock", requestTemplates = { "application/json" = "{\"statusCode\":200}" }, responses = { default = { statusCode = "200", responseParameters = {
        "method.response.header.Access-Control-Allow-Origin"  = "'${var.origin}'"
        "method.response.header.Access-Control-Allow-Headers" = "'Content-Type,Authorization'"
        "method.response.header.Access-Control-Allow-Methods" = "'GET,PUT,POST,DELETE,OPTIONS'"
      } } } }
    } }) }
  })
}

resource "aws_api_gateway_deployment" "api" {
  rest_api_id = aws_api_gateway_rest_api.api.id
  triggers    = { revision = sha1(aws_api_gateway_rest_api.api.body) }
  lifecycle { create_before_destroy = true }
}
resource "aws_api_gateway_stage" "prod" {
  rest_api_id          = aws_api_gateway_rest_api.api.id
  deployment_id        = aws_api_gateway_deployment.api.id
  stage_name           = "prod"
  xray_tracing_enabled = true
}
