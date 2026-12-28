terraform {
  required_version = ">= 1.10.0, < 2.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.assume_role.region

  assume_role {
    role_arn    = var.assume_role.role_arn
  }

  default_tags {
    tags = {
      Project   = "residencia-foundation"
      ManagedBy = "Terraform"
      Owner     = "infrastructure"
    }
  }
}
