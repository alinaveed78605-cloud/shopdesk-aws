# ==============================================================================
# File       : modules/ecr/variables.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Inputs for the ECR module.
# Tech Stack : Terraform
# ==============================================================================

variable "repo_names" {
  description = "One repository is made for each name"
  type        = list(string)
}

variable "keep_images" {
  description = "How many images to keep per repository"
  type        = number
  default     = 5
}

variable "force_delete" {
  description = "true = destroy removes the repository even if it still holds images"
  type        = bool
  default     = true
}
