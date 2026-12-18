data "aws_caller_identity" "current" {}

resource "aws_s3_bucket" "images" { bucket = "${local.p}-images-${data.aws_caller_identity.current.account_id}" }
resource "aws_s3_bucket_public_access_block" "block" {
  bucket                  = aws_s3_bucket.images.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
resource "aws_s3_bucket_cors_configuration" "cors" {
  bucket = aws_s3_bucket.images.id
  cors_rule {
    allowed_origins = [var.origin]
    allowed_methods = ["PUT", "GET"]
    allowed_headers = ["*"]
    max_age_seconds = 3600
  }
}
