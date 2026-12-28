# ==============================================================================
# File       : live/20-data/main.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Database, its password secret and the policy bucket. Kept apart
#              from the app, so the app can be rebuilt without losing data.
# Tech Stack : Terraform, Amazon RDS for PostgreSQL, Secrets Manager, S3
# Needs      : 00-network applied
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

# look up what the network folder already built
data "aws_subnets" "private" {
  filter {
    name   = "tag:Name"
    values = ["${var.name}-private-*"]
  }
}

data "aws_security_group" "db" {
  filter {
    name   = "group-name"
    values = ["${var.name}-db-sg"]
  }
}

module "rds" {
  source = "../../modules/rds"

  name                = var.name
  subnet_ids          = data.aws_subnets.private.ids
  security_group_id   = data.aws_security_group.db.id
  db_name             = var.name
  db_user             = var.name
  multi_az            = var.multi_az
  deletion_protection = var.deletion_protection
}

module "s3" {
  source = "../../modules/s3"

  name = var.name
}

# upload the policy; a changed file is uploaded again on the next apply
resource "aws_s3_object" "policy" {
  bucket       = module.s3.bucket_name
  key          = "shop_policy.txt"
  source       = local.policy_file
  source_hash  = filemd5(local.policy_file)
  content_type = "text/plain; charset=utf-8"

  depends_on = [module.s3]
}

locals {
  policy_file = "${path.module}/../../../app/shop-api/shop_policy.txt"
}
