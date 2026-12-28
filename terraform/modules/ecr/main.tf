# ==============================================================================
# File       : modules/ecr/main.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Private image stores for the shop helpdesk containers. The laptop
#              pushes images here and the server pulls them.
# Tech Stack : Terraform, Amazon ECR
# ==============================================================================

# one repository per image
resource "aws_ecr_repository" "this" {
  for_each             = toset(var.repo_names)
  name                 = each.value
  image_tag_mutability = "MUTABLE"
  force_delete         = var.force_delete

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = { Name = each.value }
}

# old images pile up and cost storage, so keep only the newest few
resource "aws_ecr_lifecycle_policy" "this" {
  for_each   = aws_ecr_repository.this
  repository = each.value.name

  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Keep only the newest images"
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = var.keep_images
      }
      action = { type = "expire" }
    }]
  })
}
