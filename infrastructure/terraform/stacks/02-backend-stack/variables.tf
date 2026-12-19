variable "allowed_origin" {
  description = "Origem HTTPS do frontend autorizada no CORS, sem caminho ou barra final."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^https://[a-zA-Z0-9.-]+(:[0-9]+)?$", var.allowed_origin))
    error_message = "Informe uma origem HTTPS como https://app.example.com, sem caminho ou barra final."
  }
}
