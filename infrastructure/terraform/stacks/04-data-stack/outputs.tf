output "backend_database" {
  description = "Entrada opcional da 02, composta apenas por referências AWS."
  value = {
    subnets    = coalesce(var.network.app_subnets, var.network.subnets)
    sg         = coalesce(var.network.app_sg, var.network.security_group_ids.lambda)
    host       = aws_db_proxy.marketplace.endpoint
    secret_arn = local.secret_arn
  }

  depends_on = [aws_db_proxy_target.marketplace]
}

output "schema_function_name" {
  description = "Função para as ações explícitas migrate e check."
  value       = aws_lambda_function.schema.function_name
}
