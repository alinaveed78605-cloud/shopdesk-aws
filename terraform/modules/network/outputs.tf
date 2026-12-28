# ==============================================================================
# File       : modules/network/outputs.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : IDs other modules and stacks need from the network.
# Tech Stack : Terraform
# ==============================================================================

output "vpc_id" {
  value = aws_vpc.this.id
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  value = aws_subnet.private[*].id
}

output "private_route_table_id" {
  value = aws_route_table.private.id
}
