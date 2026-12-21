# Armazena no S3 o estado exclusivo da stack de backend.
terraform {
  backend "s3" {
    bucket              = "residencia-foundation-state-files-637423180547"
    key                 = "residencia-foundation/02-backend-stack.tfstate"
    region              = "us-east-1"
    profile             = "residencia-terraform-backend"
    allowed_account_ids = ["637423180547"]
    encrypt             = true
    use_lockfile        = true
  }
}
