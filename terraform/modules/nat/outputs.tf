# ==============================================================================
# File       : modules/nat/outputs.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Public address the containers call out from.
# Tech Stack : Terraform
# ==============================================================================

output "public_ip" {
  value = aws_eip.this.public_ip
}
