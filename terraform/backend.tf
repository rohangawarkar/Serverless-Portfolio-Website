terraform {
  backend "s3" {
    bucket       = "portfolio-proj-backend-state-25122026"
    key          = "dev/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = false
    use_lockfile = true
  }
}