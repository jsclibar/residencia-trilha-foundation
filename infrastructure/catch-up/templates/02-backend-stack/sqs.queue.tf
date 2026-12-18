resource "aws_sqs_queue" "dlq" {
  name                      = "${local.p}-dlq"
  message_retention_seconds = 1209600
}
resource "aws_sqs_queue" "orders" {
  name                       = "${local.p}-orders"
  visibility_timeout_seconds = 90
  redrive_policy             = jsonencode({ deadLetterTargetArn = aws_sqs_queue.dlq.arn, maxReceiveCount = 3 })
}
