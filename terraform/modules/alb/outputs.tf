# ==============================================================================
# File       : modules/alb/outputs.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Address of the site and the target group for the containers.
# Tech Stack : Terraform
# ==============================================================================

output "dns_name" {
  value = aws_lb.this.dns_name
}

output "target_group_arn" {
  value = aws_lb_target_group.chat.arn
}
