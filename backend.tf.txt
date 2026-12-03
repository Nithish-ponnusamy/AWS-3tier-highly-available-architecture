
terraform {
  backend "s3" {
    bucket       = "nithish-3tier-terraform-state-2026"
    key          = "three-tier/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}
