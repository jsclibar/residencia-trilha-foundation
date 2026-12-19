resource "aws_s3_bucket_cors_configuration" "images" {
  bucket = aws_s3_bucket.images.id

  # A SPA envia e lê imagens diretamente pelas URLs pré-assinadas.
  cors_rule {
    allowed_headers = ["*"]
    allowed_methods = ["GET", "PUT"]
    allowed_origins = [var.allowed_origin]
    max_age_seconds = 3600
  }
}
