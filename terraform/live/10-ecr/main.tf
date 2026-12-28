# ==============================================================================
# File       : live/10-ecr/main.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Builds the two image stores for the shop
#              helpdesk. Kept apart from the server so stopping the server
#              never deletes the images.
# Tech Stack : Terraform, Amazon ECR
# Needs      : aws configure done, Terraform installed
# Run        : terraform init && terraform plan && terraform apply
# ==============================================================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.name
      ManagedBy = "terraform"
    }
  }
}

module "ecr" {
  source = "../../modules/ecr"

  repo_names = var.repo_names
}
