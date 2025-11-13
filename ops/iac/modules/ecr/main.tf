# ============================================================================
# ECR Module - Main Resources
# ============================================================================
# This module creates ECR repositories for web and api services with
# image scanning, lifecycle policies, encryption, and access policies.
# ============================================================================

# Local values for repository configuration
locals {
  repositories = {
    web = "web"
    api = "api"
  }
}

# ECR Repository for Web Service
resource "aws_ecr_repository" "web" {
  name                 = "${var.project_name}-web-${var.environment}"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = var.enable_image_scanning
  }

  encryption_configuration {
    encryption_type = var.kms_key_arn != null ? "KMS" : "AES256"
    kms_key         = var.kms_key_arn != null ? var.kms_key_arn : null
  }

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-web-${var.environment}"
      Service     = "web"
      Environment = var.environment
    }
  )
}

# ECR Repository for API Service
resource "aws_ecr_repository" "api" {
  name                 = "${var.project_name}-api-${var.environment}"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = var.enable_image_scanning
  }

  encryption_configuration {
    encryption_type = var.kms_key_arn != null ? "KMS" : "AES256"
    kms_key         = var.kms_key_arn != null ? var.kms_key_arn : null
  }

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-api-${var.environment}"
      Service     = "api"
      Environment = var.environment
    }
  )
}

# Lifecycle Policy for Web Repository
resource "aws_ecr_lifecycle_policy" "web" {
  repository = aws_ecr_repository.web.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep last ${var.image_retention_count} images"
        selection = {
          tagStatus     = "any"
          countType     = "imageCountMoreThan"
          countNumber   = var.image_retention_count
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 2
        description  = "Expire untagged images older than ${var.untagged_image_expiration_days} days"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = var.untagged_image_expiration_days
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}

# Lifecycle Policy for API Repository
resource "aws_ecr_lifecycle_policy" "api" {
  repository = aws_ecr_repository.api.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep last ${var.image_retention_count} images"
        selection = {
          tagStatus     = "any"
          countType     = "imageCountMoreThan"
          countNumber   = var.image_retention_count
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 2
        description  = "Expire untagged images older than ${var.untagged_image_expiration_days} days"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = var.untagged_image_expiration_days
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}

# Repository Policy for Web Repository
resource "aws_ecr_repository_policy" "web" {
  repository = aws_ecr_repository.web.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      # Allow ECS task execution role to pull images
      var.ecs_task_execution_role_arn != null ? [
        {
          Sid    = "AllowECSTaskExecutionRole"
          Effect = "Allow"
          Principal = {
            AWS = var.ecs_task_execution_role_arn
          }
          Action = [
            "ecr:GetDownloadUrlForLayer",
            "ecr:BatchGetImage",
            "ecr:BatchCheckLayerAvailability"
          ]
        }
      ] : [],
      # Allow CodeBuild role to push and pull images
      var.codebuild_role_arn != null ? [
        {
          Sid    = "AllowCodeBuildRole"
          Effect = "Allow"
          Principal = {
            AWS = var.codebuild_role_arn
          }
          Action = [
            "ecr:GetDownloadUrlForLayer",
            "ecr:BatchGetImage",
            "ecr:BatchCheckLayerAvailability",
            "ecr:PutImage",
            "ecr:InitiateLayerUpload",
            "ecr:UploadLayerPart",
            "ecr:CompleteLayerUpload"
          ]
        }
      ] : [],
      # Explicitly deny public access
      [
        {
          Sid    = "DenyPublicAccess"
          Effect = "Deny"
          Principal = "*"
          Action = [
            "ecr:*"
          ]
          Condition = {
            StringNotEquals = {
              "aws:PrincipalAccount" = data.aws_caller_identity.current.account_id
            }
          }
        }
      ]
    )
  })
}

# Repository Policy for API Repository
resource "aws_ecr_repository_policy" "api" {
  repository = aws_ecr_repository.api.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      # Allow ECS task execution role to pull images
      var.ecs_task_execution_role_arn != null ? [
        {
          Sid    = "AllowECSTaskExecutionRole"
          Effect = "Allow"
          Principal = {
            AWS = var.ecs_task_execution_role_arn
          }
          Action = [
            "ecr:GetDownloadUrlForLayer",
            "ecr:BatchGetImage",
            "ecr:BatchCheckLayerAvailability"
          ]
        }
      ] : [],
      # Allow CodeBuild role to push and pull images
      var.codebuild_role_arn != null ? [
        {
          Sid    = "AllowCodeBuildRole"
          Effect = "Allow"
          Principal = {
            AWS = var.codebuild_role_arn
          }
          Action = [
            "ecr:GetDownloadUrlForLayer",
            "ecr:BatchGetImage",
            "ecr:BatchCheckLayerAvailability",
            "ecr:PutImage",
            "ecr:InitiateLayerUpload",
            "ecr:UploadLayerPart",
            "ecr:CompleteLayerUpload"
          ]
        }
      ] : [],
      # Explicitly deny public access
      [
        {
          Sid    = "DenyPublicAccess"
          Effect = "Deny"
          Principal = "*"
          Action = [
            "ecr:*"
          ]
          Condition = {
            StringNotEquals = {
              "aws:PrincipalAccount" = data.aws_caller_identity.current.account_id
            }
          }
        }
      ]
    )
  })
}

# Data source for AWS account ID
data "aws_caller_identity" "current" {}

