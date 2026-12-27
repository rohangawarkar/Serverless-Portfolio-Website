terraform {
  backend "s3" {
    bucket       = var.backend_bucket
    key          = "dev/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = false
    use_lockfile = true
  }
}