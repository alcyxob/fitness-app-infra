# NOT ACTIVE. Terraform does not read this folder.
# Copy to environments/dev/ only when following README.md in this folder.
terraform {
  backend "s3" {
    bucket       = "fitness-app-tfstate-938835673448"
    key          = "dev/terraform.tfstate"
    region       = "eu-west-1"
    encrypt      = true
    use_lockfile = true
  }
}
