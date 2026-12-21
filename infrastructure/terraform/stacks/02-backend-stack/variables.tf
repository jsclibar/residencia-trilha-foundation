variable "allowed_origin" {
  description = "Origem HTTPS do frontend autorizada no CORS, sem caminho ou barra final."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^https://[a-zA-Z0-9.-]+(:[0-9]+)?$", var.allowed_origin))
    error_message = "Informe uma origem HTTPS como https://app.example.com, sem caminho ou barra final."
  }
}

variable "backend_database" {
  description = "Output backend_database da 04. Null usa DynamoDB."
  type = object({
    subnets    = list(string)
    sg         = string
    host       = string
    name       = optional(string, "marketplace")
    secret_arn = string
  })
  default = null
}

variable "lambda_network" {
  description = "Rede privada das Lambdas quando a origem é DynamoDB. Null mantém as funções fora da VPC nesse modo."
  type = object({
    subnets = list(string)
    sg      = string
  })
  default = null
}

variable "retain_database_eni_permissions" {
  description = "Retém permissões de ENI durante a saída da VPC, até a limpeza das interfaces."
  type        = bool
  default     = false
}
