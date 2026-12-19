resource "aws_cognito_user_pool" "marketplace" {
  name                     = "${local.resource_name_prefix}-users"
  username_attributes      = ["email"]
  auto_verified_attributes = ["email"]

  # A SPA permite que o próprio usuário se cadastre e confirme o e-mail.
  admin_create_user_config {
    allow_admin_create_user_only = false
  }

  password_policy {
    minimum_length    = 8
    require_lowercase = true
    require_numbers   = true
    require_symbols   = false
    require_uppercase = true
  }
}
