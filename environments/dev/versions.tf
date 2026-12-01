terraform {
  required_version = ">= 1.10.0" # use_lockfile (verrou S3 natif) requiert 1.10+

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}
