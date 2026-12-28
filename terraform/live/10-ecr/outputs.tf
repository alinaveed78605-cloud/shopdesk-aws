# ==============================================================================
# File       : live/10-ecr/outputs.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Print the repository addresses after apply.
# Tech Stack : Terraform
# ==============================================================================

output "repository_urls" {
  value = module.ecr.repository_urls
}
