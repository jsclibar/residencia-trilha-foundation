variable "region" { type = string }
variable "account" { type = string }
variable "origin" { type = string }
variable "prefix" { type = string }
variable "boundary" { type = string }

variable "database" {
  type    = object({ subnets = list(string), sg = string, host = string, secret_arn = string })
  default = null
}

variable "data_source" {
  type    = string
  default = "dynamodb"
  validation {
    condition     = contains(["dynamodb", "rds"], var.data_source) && (var.data_source != "rds" || var.database != null)
    error_message = "Para usar rds, informe também a conexão da stack 03."
  }
}
