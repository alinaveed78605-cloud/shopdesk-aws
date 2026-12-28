# ==============================================================================
# File       : modules/s3/outputs.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Bucket details for the app and the policy loader.
# Tech Stack : Terraform
# ==============================================================================

output "bucket_name" {
  value = aws_s3_bucket.this.id
}

output "bucket_arn" {
  value = aws_s3_bucket.this.arn
}
