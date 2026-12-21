variable "network" {
  description = "Output private_network da stack 03."
  type = object({
    vpc_id      = string
    subnets     = list(string)
    app_subnets = optional(list(string))
    app_sg      = optional(string)
    security_group_ids = object({
      lambda   = string
      proxy    = string
      database = string
    })
  })
  nullable = false

  validation {
    condition     = length(var.network.subnets) == 2 && length(distinct(var.network.subnets)) == 2
    error_message = "Informe duas subnets privadas distintas da stack 03."
  }

  validation {
    condition     = (var.network.app_subnets == null) == (var.network.app_sg == null)
    error_message = "Informe app_subnets e app_sg juntos para definir a rede das Lambdas de negócio."
  }
}

variable "postgres_engine_version" {
  description = "Versão PostgreSQL 16 suportada pelo RDS na região do laboratório."
  type        = string
  default     = "16"
}

variable "schema_package_path" {
  description = "Caminho para o ZIP do schema, relativo à stack quando não for absoluto."
  type        = string
  default     = "build/schema.zip"
}

variable "proxy_boundary_arn" {
  description = "ARN da permissions boundary do Proxy, administrada fora desta stack."
  type        = string
}

variable "schema_boundary_arn" {
  description = "ARN da permissions boundary da Lambda de schema, administrada fora desta stack."
  type        = string
}

variable "final_snapshot_identifier" {
  description = "Identificador único do snapshot final da instância na conta e região."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^residencia-f07-marketplace-[a-z0-9][a-z0-9-]{0,228}$", var.final_snapshot_identifier)) && !endswith(var.final_snapshot_identifier, "-") && !strcontains(var.final_snapshot_identifier, "--")
    error_message = "Use um identificador livre com prefixo residencia-f07-marketplace-."
  }
}
