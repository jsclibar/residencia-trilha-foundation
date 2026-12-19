resource "aws_sqs_queue" "order_events" {
  name = "${local.resource_name_prefix}-order-events"

  # A visibilidade é seis vezes o timeout de 15 segundos do processador.
  visibility_timeout_seconds = 90

  # Mantém o limite de recebimentos definido na Sprint 2.
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.order_events_dlq.arn
    maxReceiveCount     = 3
  })
}
