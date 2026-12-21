resource "aws_iam_role_policy" "frontend" {
  name = "publish-frontend"
  role = aws_iam_role.publication["frontend"].name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "s3:ListBucket"
        Resource = "arn:aws:s3:::${var.frontend_bucket}"
      },
      {
        Effect   = "Allow"
        Action   = "s3:PutObject"
        Resource = "arn:aws:s3:::${var.frontend_bucket}/*"
      },
      {
        Effect   = "Allow"
        Action   = ["cloudfront:CreateInvalidation", "cloudfront:GetInvalidation"]
        Resource = "arn:aws:cloudfront::637423180547:distribution/${var.cloudfront_distribution_id}"
      },
    ]
  })
}

resource "aws_iam_role_policy" "backend" {
  name = "publish-backend"
  role = aws_iam_role.publication["backend"].name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["lambda:GetFunction", "lambda:GetFunctionConfiguration", "lambda:UpdateFunctionCode"]
      Resource = var.function_arns
    }]
  })
}
