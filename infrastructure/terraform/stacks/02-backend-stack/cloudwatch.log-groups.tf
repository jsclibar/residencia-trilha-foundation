locals {
  lambda_function_names = {
    catalog_api     = "${local.resource_name_prefix}-catalog-api"
    order_api       = "${local.resource_name_prefix}-order-api"
    order_processor = "${local.resource_name_prefix}-order-processor"
  }
}

resource "aws_cloudwatch_log_group" "runtime" {
  for_each = local.lambda_function_names

  # Os grupos são criados antes das funções, a partir dos nomes compartilhados.
  name              = "/aws/lambda/${each.value}"
  retention_in_days = 14
}
