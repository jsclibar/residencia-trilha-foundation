data "aws_iam_openid_connect_provider" "github" {
  count = var.existing_oidc_provider_arn == null ? 0 : 1

  arn = var.existing_oidc_provider_arn

  lifecycle {
    postcondition {
      condition     = contains(self.client_id_list, "sts.amazonaws.com")
      error_message = "O provedor OIDC existente precisa aceitar a audiência sts.amazonaws.com."
    }
  }
}

resource "aws_iam_openid_connect_provider" "github" {
  count = var.existing_oidc_provider_arn == null ? 1 : 0

  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

locals {
  oidc_provider_arn = var.existing_oidc_provider_arn != null ? data.aws_iam_openid_connect_provider.github[0].arn : aws_iam_openid_connect_provider.github[0].arn
}
