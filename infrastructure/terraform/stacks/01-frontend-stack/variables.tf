variable "assume_role" {
  type = object({
    region      = string
    role_arn    = string
  })

  default = {
    region      = "us-east-1"
    role_arn    = "arn:aws:iam::637423180547:role/residencia-terraform-start-role"
  }
}

variable "frontend_bucket" {
  type = object({
    name = string
  })

  default = {
    name = "residencia-foundation-frontend-637423180547"
  }
}

variable "domain_name" {
  type        = string
  default     = "jsclibar-labs.com.br"
}

variable "cloudfront_distribution" {
  type = object({
    default_root_object = string
    price_class         = string
    origin_id           = string
    oac_name            = string

  })

  default = {
    default_root_object = "index.html"
    price_class         = "PriceClass_100"
    origin_id           = "frontend-s3"
    oac_name            = "jsclibar-labs-frontend-oac"
  }
}
