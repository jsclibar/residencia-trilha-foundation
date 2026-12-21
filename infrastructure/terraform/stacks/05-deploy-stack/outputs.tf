output "frontend_deploy_role_arn" {
  description = "Valor da variável GitHub AWS_ROLE_ARN."
  value       = aws_iam_role.publication["frontend"].arn
}

output "backend_deploy_role_arn" {
  description = "Valor da variável GitHub BACKEND_AWS_ROLE_ARN."
  value       = aws_iam_role.publication["backend"].arn
}
