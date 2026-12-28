# ==============================================================================
# File       : live/20-data/outputs.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Values the app folder reads. The secret address contains the
#              account number, so it is hidden on screen.
# Tech Stack : Terraform
# ==============================================================================

output "db_address" {
  value = module.rds.address
}

output "db_port" {
  value = module.rds.port
}

output "db_name" {
  value = module.rds.db_name
}

output "db_user" {
  value = module.rds.db_user
}

output "db_secret_arn" {
  value     = module.rds.secret_arn
  sensitive = true
}

output "policy_bucket" {
  value = module.s3.bucket_name
}

output "policy_key" {
  value = aws_s3_object.policy.key
}

# changes whenever the policy text changes
output "policy_version" {
  value = aws_s3_object.policy.source_hash
}
