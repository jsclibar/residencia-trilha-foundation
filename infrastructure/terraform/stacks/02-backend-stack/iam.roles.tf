resource "aws_iam_role" "runtime" {
  for_each = local.lambda_function_names

  name                 = each.value
  path                 = "/residencia/runtime/"
  permissions_boundary = "arn:aws:iam::637423180547:policy/ResidenciaBackendRuntimeBoundary"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}
