# providers.tf

# ##############################
# Version
# ##############################
terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.8"
    }
  }
}

# ##############################
# Provider
# ##############################
provider "aws" {
  region = var.region
}