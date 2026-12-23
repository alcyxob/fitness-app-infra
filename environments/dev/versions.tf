terraform {
  required_version = ">= 1.11" # S3 state locking without DynamoDB

  # State is not saved anywhere yet. Do not apply. The S3 backend is prepared in
  # state-rebuild/backend.tf; follow state-rebuild/README.md to switch it on.

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}
