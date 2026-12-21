resource "aws_iam_role" "publication" {
  for_each = toset(["frontend", "backend"])

  name                 = "residencia-f07-deploy-${each.key}"
  path                 = "/residencia/publication/"
  permissions_boundary = var.deployment_boundary_arns[each.key]
  max_session_duration = 3600

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = local.oidc_provider_arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          "token.actions.githubusercontent.com:sub" = var.github_subject
        }
      }
    }]
  })
}
