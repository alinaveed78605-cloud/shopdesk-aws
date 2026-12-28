# ==============================================================================
# File       : live/00-network/outputs.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Print the IDs after apply so they are easy to check.
# Tech Stack : Terraform
# ==============================================================================

output "vpc_id" {
  value = module.network.vpc_id
}

output "public_subnet_ids" {
  value = module.network.public_subnet_ids
}

output "private_subnet_ids" {
  value = module.network.private_subnet_ids
}

output "sg_ids" {
  value = module.security.sg_ids
}

output "allowed_from" {
  value = local.allowed_cidrs
}
