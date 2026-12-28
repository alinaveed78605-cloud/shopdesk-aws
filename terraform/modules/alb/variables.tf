# ==============================================================================
# File       : modules/alb/variables.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Inputs for the load balancer module.
# Tech Stack : Terraform
# ==============================================================================

variable "name" {
  description = "Prefix for every resource name"
  type        = string
}

variable "vpc_id" {
  description = "VPC of the containers"
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnets in at least two zones"
  type        = list(string)
}

variable "security_group_id" {
  description = "Firewall for the load balancer"
  type        = string
}

variable "certificate_arn" {
  description = "HTTPS certificate; empty = plain http"
  type        = string
  default     = ""
}
