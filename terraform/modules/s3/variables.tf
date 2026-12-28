# ==============================================================================
# File       : modules/s3/variables.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Inputs for the bucket module.
# Tech Stack : Terraform
# ==============================================================================

variable "name" {
  description = "Prefix for the bucket name"
  type        = string
}

variable "force_destroy" {
  description = "true = destroy removes the bucket even if it holds files"
  type        = bool
  default     = true
}
