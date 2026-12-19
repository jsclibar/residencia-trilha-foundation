resource "aws_api_gateway_deployment" "marketplace" {
  rest_api_id = aws_api_gateway_rest_api.marketplace.id

  # O deployment é um snapshot do contrato. O hash usa os campos que afetam
  # as requisições ou respostas, sem incluir os objetos inteiros do provider.
  triggers = {
    redeployment = sha256(jsonencode({
      authorizer = {
        type                           = aws_api_gateway_authorizer.marketplace.type
        identity_source                = aws_api_gateway_authorizer.marketplace.identity_source
        identity_validation_expression = aws_api_gateway_authorizer.marketplace.identity_validation_expression
        provider_arns                  = sort(tolist(aws_api_gateway_authorizer.marketplace.provider_arns))
      }
      operations = {
        for key, method in aws_api_gateway_method.operation : key => {
          path                 = local.api_routes[key].path
          resource_id          = method.resource_id
          http_method          = method.http_method
          authorization        = method.authorization
          authorization_scopes = sort(coalesce(tolist(method.authorization_scopes), []))
          authorizer_id        = method.authorizer_id
          integration_type     = aws_api_gateway_integration.operation[key].type
          integration_method   = aws_api_gateway_integration.operation[key].integration_http_method
          integration_uri      = aws_api_gateway_integration.operation[key].uri
        }
      }
      preflights = {
        for key, method in aws_api_gateway_method.preflight : key => {
          resource_id                  = method.resource_id
          http_method                  = method.http_method
          authorization                = method.authorization
          integration_type             = aws_api_gateway_integration.preflight[key].type
          passthrough_behavior         = aws_api_gateway_integration.preflight[key].passthrough_behavior
          request_templates            = aws_api_gateway_integration.preflight[key].request_templates
          method_response_status       = aws_api_gateway_method_response.preflight[key].status_code
          method_response_headers      = aws_api_gateway_method_response.preflight[key].response_parameters
          integration_response_status  = aws_api_gateway_integration_response.preflight[key].status_code
          integration_response_headers = aws_api_gateway_integration_response.preflight[key].response_parameters
        }
      }
      gateway_responses = {
        for key, response in aws_api_gateway_gateway_response.cors : key => {
          response_type       = response.response_type
          status_code         = response.status_code
          response_parameters = response.response_parameters
          response_templates  = response.response_templates
        }
      }
    }))
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_api_gateway_stage" "marketplace" {
  rest_api_id          = aws_api_gateway_rest_api.marketplace.id
  deployment_id        = aws_api_gateway_deployment.marketplace.id
  stage_name           = local.api_stage_name
  xray_tracing_enabled = true

  # As permissões devem existir antes de o stage apontar para o snapshot.
  depends_on = [aws_lambda_permission.api_gateway]
}
