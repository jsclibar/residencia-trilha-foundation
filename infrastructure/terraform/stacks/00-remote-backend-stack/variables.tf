variable "assume_role" {
  type = object({
    region      = string
    role_arn    = string
    external_id = string
  })

  default = {
    region      = "us-east-1"
    role_arn    = "arn:aws:iam::637423180547:role/terraform-role"
    external_id = "662055de-5c10-4082-9db8-f3d9979a2b2f"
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

#variable "aws_account_information" {
#type = object({
#region     = string
#profile    = string
#account_id = string
#})

#default = {
#region     = "us-east-1"
#profile    = "jsclibar-labs"
#account_id = "637423180547"
#}
#}