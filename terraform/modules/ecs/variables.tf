# ==============================================================================
# File       : modules/ecs/variables.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Inputs for the containers module.
# Tech Stack : Terraform
# ==============================================================================

variable "name" {
  description = "Prefix for every resource name"
  type        = string
}

variable "region" {
  description = "AWS region"
  type        = string
}

variable "account_id" {
  description = "AWS account number"
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnets the containers run in"
  type        = list(string)
}

variable "chat_security_group_id" {
  description = "Firewall for the chat screen"
  type        = string
}

variable "api_security_group_id" {
  description = "Firewall for the API and the loader"
  type        = string
}

variable "target_group_arn" {
  description = "Load balancer target group for the chat screen"
  type        = string
}

variable "chat_image" {
  description = "Chat screen image with its version"
  type        = string
}

variable "api_image" {
  description = "API image with its version"
  type        = string
}

variable "chat_model" {
  description = "Bedrock model that writes the answers, with the us. prefix"
  type        = string
}

variable "copies" {
  description = "How many copies of each container to keep running"
  type        = number
  default     = 2
}

variable "log_days" {
  description = "How many days to keep logs"
  type        = number
  default     = 7
}

variable "db_address" {
  description = "Database host name"
  type        = string
}

variable "db_port" {
  description = "Database port"
  type        = number
}

variable "db_name" {
  description = "Database name"
  type        = string
}

variable "db_user" {
  description = "Database user"
  type        = string
}

variable "db_secret_arn" {
  description = "Secret that holds the database password"
  type        = string
}

variable "policy_bucket" {
  description = "Bucket with the shop policy"
  type        = string
}

variable "policy_key" {
  description = "File name of the policy in the bucket"
  type        = string
}

variable "policy_version" {
  description = "Changes when the policy text changes"
  type        = string
}
