# ==============================================================================
# File       : modules/security/variables.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Inputs for the security module.
# Tech Stack : Terraform
# ==============================================================================

variable "name" {
  description = "Prefix for every resource name"
  type        = string
}

variable "vpc_id" {
  description = "VPC the firewalls belong to"
  type        = string
}

variable "allowed_cidrs" {
  description = "Address ranges allowed to open the site"
  type        = list(string)
}
