# ==============================================================================
# File       : modules/ecs/outputs.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Names needed to look at the running containers.
# Tech Stack : Terraform
# ==============================================================================

output "cluster_name" {
  value = aws_ecs_cluster.this.name
}

output "log_groups" {
  value = [aws_cloudwatch_log_group.chat.name, aws_cloudwatch_log_group.api.name]
}
