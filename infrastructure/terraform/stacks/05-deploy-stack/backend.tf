terraform {
  backend "s3" {
    bucket              = "residencia-foundation-state-files-637423180547"
    key                 = "residencia-foundation/05-deploy-stack.tfstate"
    region              = "us-east-1"
    profile             = "residencia-terraform-deploy"
    allowed_account_ids = ["637423180547"]
    encrypt             = true
    use_lockfile        = true
  }
}
