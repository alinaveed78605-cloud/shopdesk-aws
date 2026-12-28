# ==============================================================================
# File       : modules/nat/main.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Way out to the internet for the private containers. They can
#              call AWS services, but nobody outside can start a connection in.
# Tech Stack : Terraform, AWS NAT gateway
# ==============================================================================

# fixed public address for the gateway
resource "aws_eip" "this" {
  domain = "vpc"

  tags = { Name = "${var.name}-nat" }
}

resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.this.id
  subnet_id     = var.public_subnet_id

  tags = { Name = "${var.name}-nat" }
}

# private subnets send outside traffic through the gateway
resource "aws_route" "private_out" {
  route_table_id         = var.private_route_table_id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.this.id
}
