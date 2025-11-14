# CodeBuild project for Infrastructure (Terraform with security scans)
resource "aws_codebuild_project" "infra_build" {
  name          = "${var.project_name}-infra-build"
  description   = "Build project for infrastructure Terraform code with security scans"
  build_timeout = 60
  service_role  = aws_iam_role.codebuild_role.arn

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type                = "BUILD_GENERAL1_MEDIUM"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"
    privileged_mode             = false

    environment_variable {
      name  = "TERRAFORM_VERSION"
      value = "1.12.2"
    }
    environment_variable {
      name  = "TERRAFORM_WORKING_DIR"
      value = var.terraform_working_directory
    }
    environment_variable {
      name  = "AWS_DEFAULT_REGION"
      value = var.aws_region
    }
    environment_variable {
      name  = "TERRAFORM_STATE_BUCKET"
      value = var.terraform_backend_bucket
    }
    environment_variable {
      name  = "TERRAFORM_STATE_LOCK_TABLE"
      value = var.terraform_backend_dynamodb_table
    }
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = "ops/iac/buildspecs-infra/infra-build.yml"
  }

  tags = {
    Name = "${var.project_name}-infra-build"
  }
}

# CodeBuild project for Terraform Plan (Staging)
resource "aws_codebuild_project" "terraform_plan_staging" {
  name          = "${var.project_name}-terraform-plan-staging"
  description   = "Terraform plan for staging environment"
  build_timeout = 60
  service_role  = aws_iam_role.terraform_execution_role.arn

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type                = "BUILD_GENERAL1_MEDIUM"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"
    privileged_mode             = false

    environment_variable {
      name  = "TERRAFORM_VERSION"
      value = "1.12.2"
    }
    environment_variable {
      name  = "TERRAFORM_WORKING_DIR"
      value = var.terraform_working_directory
    }
    environment_variable {
      name  = "ENVIRONMENT"
      value = "staging"
    }
    environment_variable {
      name  = "AWS_DEFAULT_REGION"
      value = var.aws_region
    }
    environment_variable {
      name  = "TERRAFORM_STATE_BUCKET"
      value = var.terraform_backend_bucket
    }
    environment_variable {
      name  = "TERRAFORM_STATE_LOCK_TABLE"
      value = var.terraform_backend_dynamodb_table
    }
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = "ops/iac/buildspecs-infra/terraform-plan-staging.yml"
  }

  tags = {
    Name = "${var.project_name}-terraform-plan-staging"
  }
}

# CodeBuild project for Terraform Apply (Staging)
resource "aws_codebuild_project" "terraform_apply_staging" {
  name          = "${var.project_name}-terraform-apply-staging"
  description   = "Terraform apply for staging environment"
  build_timeout = 60
  service_role  = aws_iam_role.terraform_execution_role.arn

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type                = "BUILD_GENERAL1_MEDIUM"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"
    privileged_mode             = false

    environment_variable {
      name  = "TERRAFORM_VERSION"
      value = "1.12.2"
    }
    environment_variable {
      name  = "TERRAFORM_WORKING_DIR"
      value = var.terraform_working_directory
    }
    environment_variable {
      name  = "ENVIRONMENT"
      value = "staging"
    }
    environment_variable {
      name  = "AWS_DEFAULT_REGION"
      value = var.aws_region
    }
    environment_variable {
      name  = "TERRAFORM_STATE_BUCKET"
      value = var.terraform_backend_bucket
    }
    environment_variable {
      name  = "TERRAFORM_STATE_LOCK_TABLE"
      value = var.terraform_backend_dynamodb_table
    }
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = "ops/iac/buildspecs-infra/terraform-apply-staging.yml"
  }

  tags = {
    Name = "${var.project_name}-terraform-apply-staging"
  }
}

# CodeBuild project for Terraform Plan (Production)
resource "aws_codebuild_project" "terraform_plan_production" {
  name          = "${var.project_name}-terraform-plan-production"
  description   = "Terraform plan for production environment"
  build_timeout = 60
  service_role  = aws_iam_role.terraform_execution_role.arn

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type                = "BUILD_GENERAL1_MEDIUM"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"
    privileged_mode             = false

    environment_variable {
      name  = "TERRAFORM_VERSION"
      value = "1.12.2"
    }
    environment_variable {
      name  = "TERRAFORM_WORKING_DIR"
      value = var.terraform_working_directory
    }
    environment_variable {
      name  = "ENVIRONMENT"
      value = "production"
    }
    environment_variable {
      name  = "AWS_DEFAULT_REGION"
      value = var.aws_region
    }
    environment_variable {
      name  = "TERRAFORM_STATE_BUCKET"
      value = var.terraform_backend_bucket
    }
    environment_variable {
      name  = "TERRAFORM_STATE_LOCK_TABLE"
      value = var.terraform_backend_dynamodb_table
    }
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = "ops/iac/buildspecs-infra/terraform-plan-production.yml"
  }

  tags = {
    Name = "${var.project_name}-terraform-plan-production"
  }
}

# CodeBuild project for Terraform Apply (Production)
resource "aws_codebuild_project" "terraform_apply_production" {
  name          = "${var.project_name}-terraform-apply-production"
  description   = "Terraform apply for production environment"
  build_timeout = 60
  service_role  = aws_iam_role.terraform_execution_role.arn

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type                = "BUILD_GENERAL1_MEDIUM"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"
    privileged_mode             = false

    environment_variable {
      name  = "TERRAFORM_VERSION"
      value = "1.12.2"
    }
    environment_variable {
      name  = "TERRAFORM_WORKING_DIR"
      value = var.terraform_working_directory
    }
    environment_variable {
      name  = "ENVIRONMENT"
      value = "production"
    }
    environment_variable {
      name  = "AWS_DEFAULT_REGION"
      value = var.aws_region
    }
    environment_variable {
      name  = "TERRAFORM_STATE_BUCKET"
      value = var.terraform_backend_bucket
    }
    environment_variable {
      name  = "TERRAFORM_STATE_LOCK_TABLE"
      value = var.terraform_backend_dynamodb_table
    }
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = "ops/iac/buildspecs-infra/terraform-apply-production.yml"
  }

  tags = {
    Name = "${var.project_name}-terraform-apply-production"
  }
}

# CodeBuild project for Frontend Build
resource "aws_codebuild_project" "frontend_build" {
  name          = "${var.project_name}-frontend-build"
  description   = "Build project for frontend static assets"
  build_timeout = 30
  service_role  = aws_iam_role.codebuild_role.arn

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type                = "BUILD_GENERAL1_SMALL"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"
    privileged_mode             = false

    environment_variable {
      name  = "NODE_VERSION"
      value = "20"
    }
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = "packages/web/buildspecs-web/frontend-build.yml"
  }

  tags = {
    Name = "${var.project_name}-frontend-build"
  }
}

# CodeBuild project for Frontend Deploy (Staging)
resource "aws_codebuild_project" "frontend_deploy_staging" {
  name          = "${var.project_name}-frontend-deploy-staging"
  description   = "Deploy frontend to S3 staging and invalidate CloudFront"
  build_timeout = 30
  service_role  = aws_iam_role.codebuild_role.arn

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type                = "BUILD_GENERAL1_SMALL"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"
    privileged_mode             = false

    environment_variable {
      name  = "S3_BUCKET"
      value = var.s3_bucket_frontend_staging
    }
    environment_variable {
      name  = "CLOUDFRONT_DISTRIBUTION_ID"
      value = var.cloudfront_distribution_id_staging
    }
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = "packages/web/buildspecs-web/frontend-deploy-staging.yml"
  }

  tags = {
    Name = "${var.project_name}-frontend-deploy-staging"
  }
}

# CodeBuild project for Frontend Deploy (Production)
resource "aws_codebuild_project" "frontend_deploy_production" {
  name          = "${var.project_name}-frontend-deploy-production"
  description   = "Deploy frontend to S3 production and invalidate CloudFront"
  build_timeout = 30
  service_role  = aws_iam_role.codebuild_role.arn

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type                = "BUILD_GENERAL1_SMALL"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"
    privileged_mode             = false

    environment_variable {
      name  = "S3_BUCKET"
      value = var.s3_bucket_frontend_production
    }
    environment_variable {
      name  = "CLOUDFRONT_DISTRIBUTION_ID"
      value = var.cloudfront_distribution_id_production
    }
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = "packages/web/buildspecs-web/frontend-deploy-production.yml"
  }

  tags = {
    Name = "${var.project_name}-frontend-deploy-production"
  }
}

# CodeBuild project for Backend Build (Docker)
resource "aws_codebuild_project" "backend_build" {
  name          = "${var.project_name}-backend-build"
  description   = "Build Docker image for backend API and push to ECR"
  build_timeout = 60
  service_role  = aws_iam_role.codebuild_role.arn

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type                = "BUILD_GENERAL1_MEDIUM"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"
    privileged_mode             = true

    environment_variable {
      name  = "AWS_DEFAULT_REGION"
      value = var.aws_region
    }
    environment_variable {
      name  = "AWS_ACCOUNT_ID"
      value = data.aws_caller_identity.current.account_id
    }
    environment_variable {
      name  = "ECR_REPOSITORY"
      value = var.ecr_repository_api
    }
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = "packages/api/buildspecs-api/backend-build.yml"
  }

  tags = {
    Name = "${var.project_name}-backend-build"
  }
}

# CodeBuild project for Backend Deploy (Staging)
resource "aws_codebuild_project" "backend_deploy_staging" {
  name          = "${var.project_name}-backend-deploy-staging"
  description   = "Deploy backend to ECS staging"
  build_timeout = 30
  service_role  = aws_iam_role.codebuild_role.arn

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type                = "BUILD_GENERAL1_SMALL"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"
    privileged_mode             = false

    environment_variable {
      name  = "AWS_DEFAULT_REGION"
      value = var.aws_region
    }
    environment_variable {
      name  = "ECS_CLUSTER"
      value = var.ecs_cluster_staging
    }
    environment_variable {
      name  = "ECS_SERVICE"
      value = var.ecs_service_staging
    }
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = "packages/api/buildspecs-api/backend-deploy-staging.yml"
  }

  tags = {
    Name = "${var.project_name}-backend-deploy-staging"
  }
}

# CodeBuild project for Backend Deploy (Production)
resource "aws_codebuild_project" "backend_deploy_production" {
  name          = "${var.project_name}-backend-deploy-production"
  description   = "Deploy backend to ECS production"
  build_timeout = 30
  service_role  = aws_iam_role.codebuild_role.arn

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type                = "BUILD_GENERAL1_SMALL"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"
    privileged_mode             = false

    environment_variable {
      name  = "AWS_DEFAULT_REGION"
      value = var.aws_region
    }
    environment_variable {
      name  = "ECS_CLUSTER"
      value = var.ecs_cluster_production
    }
    environment_variable {
      name  = "ECS_SERVICE"
      value = var.ecs_service_production
    }
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = "packages/api/buildspecs-api/backend-deploy-production.yml"
  }

  tags = {
    Name = "${var.project_name}-backend-deploy-production"
  }
}

# CodeBuild project for Health Check
resource "aws_codebuild_project" "health_check" {
  name          = "${var.project_name}-health-check"
  description   = "Health check endpoint validation"
  build_timeout = 10
  service_role  = aws_iam_role.codebuild_role.arn

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type                = "BUILD_GENERAL1_SMALL"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"
    privileged_mode             = false
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = "packages/api/buildspecs-api/health-check.yml"
  }

  tags = {
    Name = "${var.project_name}-health-check"
  }
}

# Data source for AWS account ID
data "aws_caller_identity" "current" {}

