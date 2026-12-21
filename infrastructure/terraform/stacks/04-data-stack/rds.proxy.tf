resource "aws_db_proxy" "marketplace" {
  name                   = "residencia-f07-marketplace"
  engine_family          = "POSTGRESQL"
  require_tls            = true
  role_arn               = aws_iam_role.proxy.arn
  vpc_subnet_ids         = var.network.subnets
  vpc_security_group_ids = [var.network.security_group_ids.proxy]

  auth {
    auth_scheme               = "SECRETS"
    iam_auth                  = "DISABLED"
    client_password_auth_type = "POSTGRES_SCRAM_SHA_256"
    secret_arn                = local.secret_arn
  }

  depends_on = [aws_iam_role_policy.proxy_secret]
}
