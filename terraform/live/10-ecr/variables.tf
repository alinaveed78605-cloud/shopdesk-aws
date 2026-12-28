# ==============================================================================
# File       : live/10-ecr/variables.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Settings for the ECR live folder.
# Tech Stack : Terraform
# ==============================================================================

variable "region" {
  description = "AWS region to build in"
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Project name used in tags"
  type        = string
  default     = "shopdesk"
}

variable "repo_names" {
  description = "Images that need a repository"
  type        = list(string)
  default     = ["shop-api", "shop-chat"]
}
