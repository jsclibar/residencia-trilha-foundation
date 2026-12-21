resource "aws_iam_role" "proxy" {
  name                 = "residencia-f07-marketplace-proxy"
  path                 = "/residencia/runtime/"
  permissions_boundary = var.proxy_boundary_arn
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "rds.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role" "schema" {
  name                 = "residencia-f07-marketplace-schema"
  path                 = "/residencia/runtime/"
  permissions_boundary = var.schema_boundary_arn
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}
