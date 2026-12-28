# ==============================================================================
# File       : modules/rds/outputs.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Database details the app needs to connect.
# Tech Stack : Terraform
# ==============================================================================

output "address" {
  value = aws_db_instance.this.address
}

output "port" {
  value = aws_db_instance.this.port
}

output "db_name" {
  value = aws_db_instance.this.db_name
}

output "db_user" {
  value = aws_db_instance.this.username
}

# where the password lives, not the password itself
output "secret_arn" {
  value = aws_db_instance.this.master_user_secret[0].secret_arn
}
