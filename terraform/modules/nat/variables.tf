# ==============================================================================
# File       : modules/nat/variables.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Inputs for the NAT module.
# Tech Stack : Terraform
# ==============================================================================

variable "name" {
  description = "Prefix for every resource name"
  type        = string
}

variable "public_subnet_id" {
  description = "Public subnet the gateway sits in"
  type        = string
}

variable "private_route_table_id" {
  description = "Route table of the private subnets"
  type        = string
}
