locals {
  secret_arn = aws_db_instance.marketplace.master_user_secret[0].secret_arn

  database_secret_permission = {
    Effect   = "Allow"
    Action   = "secretsmanager:GetSecretValue"
    Resource = local.secret_arn
  }
}

resource "aws_iam_role_policy" "proxy_secret" {
  name = "read-marketplace-secret"
  role = aws_iam_role.proxy.name
  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [local.database_secret_permission]
  })
}

resource "aws_iam_role_policy" "schema" {
  name = "schema-runtime"
  role = aws_iam_role.schema.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      local.database_secret_permission,
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "${aws_cloudwatch_log_group.schema.arn}:log-stream:*"
      },
      {
        Effect = "Allow"
        Action = [
          "ec2:CreateNetworkInterface",
          "ec2:DescribeNetworkInterfaces",
          "ec2:DescribeSubnets",
          "ec2:DeleteNetworkInterface",
          "ec2:AssignPrivateIpAddresses",
          "ec2:UnassignPrivateIpAddresses",
        ]
        Resource = "*"
      },
    ]
  })
}
