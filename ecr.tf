# -----------------------------------------------------------------------------
# ECR Repository – agent container images
# -----------------------------------------------------------------------------

resource "aws_ecr_repository" "this" {
  count = var.create_ecr ? 1 : 0

  name                 = coalesce(var.ecr_repository_name, "${local.name_prefix}-agent")
  image_tag_mutability = var.ecr_image_tag_mutability
  force_delete         = true

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "KMS"
    kms_key         = local.kms_key_arn
  }

  tags = merge(local.tags, {
    Name = coalesce(var.ecr_repository_name, "${local.name_prefix}-agent")
  })
}

resource "aws_ecr_lifecycle_policy" "this" {
  count = var.create_ecr ? 1 : 0

  repository = aws_ecr_repository.this[0].name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Retain last ${var.ecr_max_image_count} images"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = var.ecr_max_image_count
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}
