variable "github_subject" {
  description = "Subject OIDC exato do fork para a branch main."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^repo:[^/:*?[:space:]]+/[^/:*?[:space:]]+:ref:refs/heads/main$", var.github_subject))
    error_message = "Informe o subject exato repo:OWNER/REPO:ref:refs/heads/main."
  }
}

variable "existing_oidc_provider_arn" {
  description = "ARN do provedor GitHub compartilhado. Use null somente após confirmar sua ausência."
  type        = string
  nullable    = true
  default     = "arn:aws:iam::637423180547:oidc-provider/token.actions.githubusercontent.com"

  validation {
    condition     = var.existing_oidc_provider_arn == null || var.existing_oidc_provider_arn == "arn:aws:iam::637423180547:oidc-provider/token.actions.githubusercontent.com"
    error_message = "Use o provedor GitHub Actions da conta do laboratório ou null."
  }
}

variable "frontend_bucket" {
  description = "Nome do bucket de publicação da stack 01."
  type        = string
}

variable "cloudfront_distribution_id" {
  description = "ID da distribuição da stack 01."
  type        = string
}

variable "function_arns" {
  description = "ARNs exatos das três funções de negócio da 02 publicadas pelo workflow de backend."
  type        = list(string)
  nullable    = false

  validation {
    condition = length(var.function_arns) == 3 && toset(var.function_arns) == toset([
      "arn:aws:lambda:us-east-1:637423180547:function:residencia-f06-catalog-api",
      "arn:aws:lambda:us-east-1:637423180547:function:residencia-f06-order-api",
      "arn:aws:lambda:us-east-1:637423180547:function:residencia-f06-order-processor",
    ])
    error_message = "Informe os três ARNs de negócio da stack 02, sem a função de schema."
  }
}

variable "deployment_boundary_arns" {
  description = "ARNs das boundaries de publicação administradas fora da stack."
  type = object({
    frontend = string
    backend  = string
  })
}
