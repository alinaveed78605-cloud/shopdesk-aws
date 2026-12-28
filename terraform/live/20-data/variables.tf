# ==============================================================================
# File       : live/20-data/variables.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Settings for the data folder.
# Tech Stack : Terraform
# ==============================================================================

variable "region" {
  description = "AWS region to build in"
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Prefix for resource names, also the database and user name"
  type        = string
  default     = "shopdesk"
}

variable "multi_az" {
  description = "true = standby database in a second zone"
  type        = bool
  default     = false
}

variable "deletion_protection" {
  description = "true = block deletes and take a last snapshot"
  type        = bool
  default     = false
}
