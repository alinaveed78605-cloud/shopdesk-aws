# ==============================================================================
# File       : modules/rds/variables.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Inputs for the database module.
# Tech Stack : Terraform
# ==============================================================================

variable "name" {
  description = "Prefix for every resource name"
  type        = string
}

variable "subnet_ids" {
  description = "Private subnets in at least two zones"
  type        = list(string)
}

variable "security_group_id" {
  description = "Firewall for the database"
  type        = string
}

variable "engine_version" {
  description = "PostgreSQL major version, AWS picks the latest minor"
  type        = string
  default     = "17"
}

variable "instance_class" {
  description = "Database server size"
  type        = string
  default     = "db.t4g.micro"
}

variable "storage_gb" {
  description = "Disk size in GB"
  type        = number
  default     = 20
}

variable "db_name" {
  description = "Database created at first start"
  type        = string
}

variable "db_user" {
  description = "Main database user"
  type        = string
}

variable "multi_az" {
  description = "true = keep a standby copy in a second zone, doubles the cost"
  type        = bool
  default     = false
}

variable "backup_days" {
  description = "How many days of automatic backups to keep"
  type        = number
  default     = 1
}

variable "deletion_protection" {
  description = "true = block deletes and take a last snapshot, use for production"
  type        = bool
  default     = false
}
