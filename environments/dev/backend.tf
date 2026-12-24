# State of the live dev environment, rebuilt on 2026-12-24 (see state-rebuild/README.md).
terraform {
  backend "s3" {
    bucket       = "fitness-app-tfstate-938835673448"
    key          = "dev/terraform.tfstate"
    region       = "eu-west-1"
    encrypt      = true
    use_lockfile = true
  }
}
