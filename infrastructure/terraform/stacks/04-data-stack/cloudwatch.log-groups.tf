resource "aws_cloudwatch_log_group" "schema" {
  name              = "/aws/lambda/residencia-f07-marketplace-schema"
  retention_in_days = 14
}
