# O vínculo recebe as tags padrão do provider. A policy de provisionamento
# autoriza a aplicação e a leitura dessas tags no ARN do vínculo.
resource "aws_lambda_event_source_mapping" "order_events" {
  event_source_arn        = aws_sqs_queue.order_events.arn
  function_name           = aws_lambda_function.order_processor.arn
  batch_size              = 10
  function_response_types = ["ReportBatchItemFailures"]

  depends_on = [aws_iam_role_policy.order_processor]
}
