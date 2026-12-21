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
  region              = "us-east-1"
  profile             = "residencia-terraform-network"
  allowed_account_ids = ["637423180547"]

  default_tags {
    tags = {
      Project   = "residencia-foundation"
      ManagedBy = "Terraform"
      Owner     = "infrastructure"
      Stack     = "03-network-stack"
    }
  }
}
