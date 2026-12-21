variable "vpc_cidr" {
  description = "CIDR IPv4 da VPC privada."
  type        = string
  default     = "10.40.0.0/24"
  validation {
    condition     = can(cidrsubnet(var.vpc_cidr, 2, 1)) && !strcontains(var.vpc_cidr, ":")
    error_message = "Informe um CIDR IPv4 que permita criar as subnets privadas."
  }
}
