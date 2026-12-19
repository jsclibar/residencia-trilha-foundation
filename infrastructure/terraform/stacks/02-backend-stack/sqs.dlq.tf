resource "aws_sqs_queue" "order_events_dlq" {
  name                      = "${local.resource_name_prefix}-order-events-dlq"
  message_retention_seconds = 1209600
}
