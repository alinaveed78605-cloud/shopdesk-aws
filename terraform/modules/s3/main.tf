# ==============================================================================
# File       : modules/s3/main.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Private bucket for the shop policy, so the policy can change
#              without building a new image.
# Tech Stack : Terraform, Amazon S3
# ==============================================================================

# bucket names are shared by all of AWS, so let AWS add a unique ending
resource "aws_s3_bucket" "this" {
  bucket_prefix = "${var.name}-policy-"
  force_destroy = var.force_destroy

  tags = { Name = "${var.name}-policy" }
}

# nothing in this bucket can ever be made public
resource "aws_s3_bucket_public_access_block" "this" {
  bucket                  = aws_s3_bucket.this.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# keep old versions, so a bad policy upload can be undone
resource "aws_s3_bucket_versioning" "this" {
  bucket = aws_s3_bucket.this.id

  versioning_configuration {
    status = "Enabled"
  }
}
