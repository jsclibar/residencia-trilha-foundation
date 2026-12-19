output "marketplace_api_url" {
  description = "URL da API REST do marketplace, incluindo o stage."
  value       = aws_api_gateway_stage.marketplace.invoke_url
}

output "cognito_user_pool_id" {
  description = "ID do user pool do Cognito usado pelo frontend."
  value       = aws_cognito_user_pool.marketplace.id
}

output "cognito_user_pool_client_id" {
  description = "ID do app client público do Cognito usado pelo frontend."
  value       = aws_cognito_user_pool_client.frontend.id
}
