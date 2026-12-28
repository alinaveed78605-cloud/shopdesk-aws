# ==============================================================================
# File       : live/30-app/outputs.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Print the site address and the names used for checking.
# Tech Stack : Terraform
# ==============================================================================

output "site_url" {
  value = "${var.certificate_arn == "" ? "http" : "https"}://${module.alb.dns_name}"
}

output "cluster_name" {
  value = module.ecs.cluster_name
}

output "log_groups" {
  value = module.ecs.log_groups
}
