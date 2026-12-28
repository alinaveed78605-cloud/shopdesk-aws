# ==============================================================================
# File       : live/30-app/variables.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Settings for the app folder.
# Tech Stack : Terraform
# ==============================================================================

variable "region" {
  description = "AWS region to build in"
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Prefix used by all resources"
  type        = string
  default     = "shopdesk"
}

variable "image_version" {
  description = "Image version to run, same as given to push_images.py"
  type        = string
  default     = "2.0"
}

variable "copies" {
  description = "How many copies of each container to keep running"
  type        = number
  default     = 2
}

variable "chat_model" {
  description = "Bedrock model that writes the answers"
  type        = string
  default     = "us.amazon.nova-pro-v1:0"
}

variable "certificate_arn" {
  description = "HTTPS certificate; empty = plain http"
  type        = string
  default     = ""
}
