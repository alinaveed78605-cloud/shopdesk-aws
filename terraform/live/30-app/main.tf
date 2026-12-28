# ==============================================================================
# File       : live/30-app/main.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : The running app: way out for private containers, load balancer
#              and containers. Costs money by the hour, so destroy it when it is
#              not needed.
# Tech Stack : Terraform, Amazon ECS on Fargate, ALB, NAT gateway
# Needs      : 00-network, 10-ecr and 20-data applied, images pushed,
#              python3 with boto3 on this machine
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

data "aws_caller_identity" "current" {}

# look up what the network folder already built
data "aws_vpc" "this" {
  filter {
    name   = "tag:Name"
    values = ["${var.name}-vpc"]
  }
}

data "aws_subnets" "public" {
  filter {
    name   = "tag:Name"
    values = ["${var.name}-public-*"]
  }
}

data "aws_subnets" "private" {
  filter {
    name   = "tag:Name"
    values = ["${var.name}-private-*"]
  }
}

data "aws_route_table" "private" {
  filter {
    name   = "tag:Name"
    values = ["${var.name}-private-rt"]
  }
}

data "aws_security_group" "this" {
  for_each = toset(["alb", "chat", "api"])

  filter {
    name   = "group-name"
    values = ["${var.name}-${each.key}-sg"]
  }
}

data "aws_ecr_repository" "this" {
  for_each = toset(["shop-api", "shop-chat"])
  name     = each.key
}

# database and bucket details from the data folder
data "terraform_remote_state" "data" {
  backend = "local"

  config = {
    path = "${path.module}/../20-data/terraform.tfstate"
  }
}

locals {
  data = data.terraform_remote_state.data.outputs
}

module "nat" {
  source = "../../modules/nat"

  name                   = var.name
  public_subnet_id       = sort(data.aws_subnets.public.ids)[0]
  private_route_table_id = data.aws_route_table.private.id
}

module "alb" {
  source = "../../modules/alb"

  name              = var.name
  vpc_id            = data.aws_vpc.this.id
  public_subnet_ids = data.aws_subnets.public.ids
  security_group_id = data.aws_security_group.this["alb"].id
  certificate_arn   = var.certificate_arn
}

module "ecs" {
  source = "../../modules/ecs"

  name       = var.name
  region     = var.region
  account_id = data.aws_caller_identity.current.account_id

  private_subnet_ids     = data.aws_subnets.private.ids
  chat_security_group_id = data.aws_security_group.this["chat"].id
  api_security_group_id  = data.aws_security_group.this["api"].id
  target_group_arn       = module.alb.target_group_arn

  chat_image = "${data.aws_ecr_repository.this["shop-chat"].repository_url}:${var.image_version}"
  api_image  = "${data.aws_ecr_repository.this["shop-api"].repository_url}:${var.image_version}"
  chat_model = var.chat_model
  copies     = var.copies

  db_address     = local.data.db_address
  db_port        = local.data.db_port
  db_name        = local.data.db_name
  db_user        = local.data.db_user
  db_secret_arn  = local.data.db_secret_arn
  policy_bucket  = local.data.policy_bucket
  policy_key     = local.data.policy_key
  policy_version = local.data.policy_version

  # containers cannot pull images or reach Bedrock until the way out exists
  depends_on = [module.nat, module.alb]
}
