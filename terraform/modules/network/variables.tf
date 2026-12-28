# ==============================================================================
# File       : modules/network/variables.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Inputs for the network module.
# Tech Stack : Terraform
# ==============================================================================

variable "name" {
  description = "Prefix for every resource name"
  type        = string
}

variable "vpc_cidr" {
  description = "Address range of the whole VPC"
  type        = string
}

variable "azs" {
  description = "Zones to spread the subnets over"
  type        = list(string)
}

variable "public_subnet_cidrs" {
  description = "One range per public subnet, same order as azs"
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "One range per private subnet, same order as azs"
  type        = list(string)
}
