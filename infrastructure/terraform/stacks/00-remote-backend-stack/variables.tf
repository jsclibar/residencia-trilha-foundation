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

variable "state_bucket" {
  type = object({
    name = string
  })

  default = {
    name = "residencia-foundation-state-files-637423180547"
  }
}