resource "aws_cognito_user_pool_client" "frontend" {
  name                          = "${local.resource_name_prefix}-web"
  user_pool_id                  = aws_cognito_user_pool.marketplace.id
  generate_secret               = false
  explicit_auth_flows           = ["ALLOW_USER_SRP_AUTH", "ALLOW_REFRESH_TOKEN_AUTH"]
  prevent_user_existence_errors = "ENABLED"
}
