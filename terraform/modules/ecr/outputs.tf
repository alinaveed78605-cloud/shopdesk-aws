# ==============================================================================
# File       : modules/ecr/outputs.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Repository addresses needed for docker push and pull.
# Tech Stack : Terraform
# ==============================================================================

output "repository_urls" {
  value = { for name, repo in aws_ecr_repository.this : name => repo.repository_url }
}
