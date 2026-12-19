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
  profile             = "jsclibar-labs"
  allowed_account_ids = ["637423180547"]

  assume_role {
    role_arn = "arn:aws:iam::637423180547:role/ResidenciaBackendTerraformProvisioner"
  }

  default_tags {
    tags = {
      Project   = "residencia-foundation"
      ManagedBy = "Terraform"
      Owner     = "infrastructure"
    }
  }
}
