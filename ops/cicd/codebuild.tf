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
    
    # Terraform variables (TF_VAR_* prefix - Terraform automatically reads these)
    environment_variable {
      name  = "TF_VAR_aws_region"
      value = var.aws_region
    }
    environment_variable {
      name  = "TF_VAR_project_name"
      value = var.project_name
    }
    environment_variable {
      name  = "TF_VAR_environment"
      value = "staging"
    }
    environment_variable {
      name  = "TF_VAR_primary_region"
      value = var.aws_region
    }
    environment_variable {
      name  = "TF_VAR_secondary_region"
      value = "eu-north-1"
    }
    environment_variable {
      name  = "TF_VAR_enable_multi_region"
      value = "true"
    }
    environment_variable {
      name  = "TF_VAR_vpc_cidr"
      value = "10.0.0.0/16"
    }
    # List values as JSON strings (Terraform will parse them)
    environment_variable {
      name  = "TF_VAR_public_subnets"
      value = "[\"10.0.1.0/24\",\"10.0.2.0/24\"]"
    }
    environment_variable {
      name  = "TF_VAR_private_subnets"
      value = "[\"10.0.11.0/24\",\"10.0.12.0/24\"]"
    }
    environment_variable {
      name  = "TF_VAR_azs"
      value = "[\"us-east-1a\",\"us-east-1b\"]"
    }
    environment_variable {
      name  = "TF_VAR_api_cpu"
      value = "512"
    }
    environment_variable {
      name  = "TF_VAR_api_memory"
      value = "1024"
    }
    environment_variable {
      name  = "TF_VAR_api_desired_count"
      value = "2"
    }
    environment_variable {
      name  = "TF_VAR_log_retention_days"
      value = "7"
    }
    environment_variable {
      name  = "TF_VAR_edge_domain_name"
      value = "lerdi.devops.konitron.com"
    }
    environment_variable {
      name  = "TF_VAR_edge_route53_create_hosted_zone"
      value = "false"  # Use existing hosted zone
    }
    environment_variable {
      name  = "TF_VAR_edge_route53_zone_name"
      value = "lerdi.devops.konitron.com"  # Lookup existing zone by name
    }
    environment_variable {
      name  = "TF_VAR_edge_cloudfront_s3_bucket_name"
      value = var.s3_bucket_frontend_staging
    }
    environment_variable {
      name  = "TF_VAR_sns_notification_emails"
      value = jsonencode(var.sns_notification_emails)
    }
    environment_variable {
      name  = "TF_VAR_db_engine"
      value = "postgres"
    }
    environment_variable {
      name  = "TF_VAR_db_instance_class"
      value = "db.t3.micro"
    }
    environment_variable {
      name  = "TF_VAR_db_name"
      value = "teamprojectdashboard"
    }
    environment_variable {
      name  = "TF_VAR_db_username_secret_name"
      value = "${var.project_name}/db/username"
    }
    environment_variable {
      name  = "TF_VAR_db_password_secret_name"
      value = "${var.project_name}/db/password"
    }
    environment_variable {
      name  = "TF_VAR_jwt_secret_name"
      value = "${var.project_name}/jwt/secret"
    }
    environment_variable {
      name  = "TF_VAR_alb_name"
      value = "${var.project_name}-alb"
    }
    environment_variable {
      name  = "TF_VAR_alb_api_target_port"
      value = "5002"
    }
    environment_variable {
      name  = "TF_VAR_alb_health_check_path_api"
      value = "/health"
    }
    # ECR image - update this value when deploying new images
    environment_variable {
      name  = "TF_VAR_ecr_image_api"
      value = "103441327537.dkr.ecr.us-east-1.amazonaws.com/team-project-dashboard-api:latest"
    }
    environment_variable {
      name  = "TF_VAR_terraform_state_bucket"
      value = var.terraform_backend_bucket
    }
    environment_variable {
      name  = "TF_VAR_terraform_state_region"
      value = var.terraform_backend_region
    }
    environment_variable {
      name  = "TF_VAR_terraform_state_lock_table"
      value = var.terraform_backend_dynamodb_table
    }
    environment_variable {
      name  = "TF_VAR_ecr_image_retention_count"
      value = "10"
    }
    environment_variable {
      name  = "TF_VAR_db_allocated_storage"
      value = "20"
    }
    environment_variable {
      name  = "TF_VAR_db_backup_retention_period"
      value = "1"  # Free tier limit (max 1 day)
    }
    environment_variable {
      name  = "TF_VAR_redis_node_type"
      value = "cache.t3.micro"
    }
    environment_variable {
      name  = "TF_VAR_edge_waf_name"
      value = "${var.project_name}-waf"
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
  description   = "Terraform apply for staging environment - Primary source: source_output artifact"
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
    
    # Terraform variables (TF_VAR_* prefix - Terraform automatically reads these)
    environment_variable {
      name  = "TF_VAR_aws_region"
      value = var.aws_region
    }
    environment_variable {
      name  = "TF_VAR_project_name"
      value = var.project_name
    }
    environment_variable {
      name  = "TF_VAR_environment"
      value = "staging"
    }
    environment_variable {
      name  = "TF_VAR_primary_region"
      value = var.aws_region
    }
    environment_variable {
      name  = "TF_VAR_secondary_region"
      value = "eu-north-1"
    }
    environment_variable {
      name  = "TF_VAR_enable_multi_region"
      value = "true"
    }
    environment_variable {
      name  = "TF_VAR_vpc_cidr"
      value = "10.0.0.0/16"
    }
    # List values as JSON strings (Terraform will parse them)
    environment_variable {
      name  = "TF_VAR_public_subnets"
      value = "[\"10.0.1.0/24\",\"10.0.2.0/24\"]"
    }
    environment_variable {
      name  = "TF_VAR_private_subnets"
      value = "[\"10.0.11.0/24\",\"10.0.12.0/24\"]"
    }
    environment_variable {
      name  = "TF_VAR_azs"
      value = "[\"us-east-1a\",\"us-east-1b\"]"
    }
    environment_variable {
      name  = "TF_VAR_api_cpu"
      value = "512"
    }
    environment_variable {
      name  = "TF_VAR_api_memory"
      value = "1024"
    }
    environment_variable {
      name  = "TF_VAR_api_desired_count"
      value = "2"
    }
    environment_variable {
      name  = "TF_VAR_log_retention_days"
      value = "7"
    }
    environment_variable {
      name  = "TF_VAR_edge_domain_name"
      value = "lerdi.devops.konitron.com"
    }
    environment_variable {
      name  = "TF_VAR_edge_route53_create_hosted_zone"
      value = "false"  # Use existing hosted zone
    }
    environment_variable {
      name  = "TF_VAR_edge_route53_zone_name"
      value = "lerdi.devops.konitron.com"  # Lookup existing zone by name
    }
    environment_variable {
      name  = "TF_VAR_edge_cloudfront_s3_bucket_name"
      value = var.s3_bucket_frontend_staging
    }
    environment_variable {
      name  = "TF_VAR_sns_notification_emails"
      value = jsonencode(var.sns_notification_emails)
    }
    environment_variable {
      name  = "TF_VAR_db_engine"
      value = "postgres"
    }
    environment_variable {
      name  = "TF_VAR_db_instance_class"
      value = "db.t3.micro"
    }
    environment_variable {
      name  = "TF_VAR_db_name"
      value = "teamprojectdashboard"
    }
    environment_variable {
      name  = "TF_VAR_db_username_secret_name"
      value = "${var.project_name}/db/username"
    }
    environment_variable {
      name  = "TF_VAR_db_password_secret_name"
      value = "${var.project_name}/db/password"
    }
    environment_variable {
      name  = "TF_VAR_jwt_secret_name"
      value = "${var.project_name}/jwt/secret"
    }
    environment_variable {
      name  = "TF_VAR_alb_name"
      value = "${var.project_name}-alb"
    }
    environment_variable {
      name  = "TF_VAR_alb_api_target_port"
      value = "5002"
    }
    environment_variable {
      name  = "TF_VAR_alb_health_check_path_api"
      value = "/health"
    }
    # ECR image - update this value when deploying new images
    environment_variable {
      name  = "TF_VAR_ecr_image_api"
      value = "103441327537.dkr.ecr.us-east-1.amazonaws.com/team-project-dashboard-api:latest"
    }
    environment_variable {
      name  = "TF_VAR_terraform_state_bucket"
      value = var.terraform_backend_bucket
    }
    environment_variable {
      name  = "TF_VAR_terraform_state_region"
      value = var.terraform_backend_region
    }
    environment_variable {
      name  = "TF_VAR_terraform_state_lock_table"
      value = var.terraform_backend_dynamodb_table
    }
    environment_variable {
      name  = "TF_VAR_ecr_image_retention_count"
      value = "10"
    }
    environment_variable {
      name  = "TF_VAR_db_allocated_storage"
      value = "20"
    }
    environment_variable {
      name  = "TF_VAR_db_backup_retention_period"
      value = "1"  # Free tier limit (max 1 day)
    }
    environment_variable {
      name  = "TF_VAR_redis_node_type"
      value = "cache.t3.micro"
    }
    environment_variable {
      name  = "TF_VAR_edge_waf_name"
      value = "${var.project_name}-waf"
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

# CodeBuild project for Frontend Terraform Plan (Staging)
resource "aws_codebuild_project" "frontend_terraform_plan_staging" {
  name          = "${var.project_name}-frontend-terraform-plan-staging"
  description   = "Terraform plan for frontend infrastructure in staging environment"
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
    buildspec = "packages/web/buildspecs-web/terraform-plan-staging.yml"
  }

  tags = {
    Name = "${var.project_name}-frontend-terraform-plan-staging"
  }
}

# CodeBuild project for Frontend Terraform Apply (Staging)
resource "aws_codebuild_project" "frontend_terraform_apply_staging" {
  name          = "${var.project_name}-frontend-terraform-apply-staging"
  description   = "Terraform apply for frontend infrastructure in staging environment"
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
    buildspec = "packages/web/buildspecs-web/terraform-apply-staging.yml"
  }

  tags = {
    Name = "${var.project_name}-frontend-terraform-apply-staging"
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
    # The deploy buildspec is included in the frontend build artifact as
    # `frontend-deploy-staging.yml` so the deploy CodeBuild can run even when
    # it receives only the build artifact from the pipeline.
    buildspec = "frontend-deploy-staging.yml"
  }

  tags = {
    Name = "${var.project_name}-frontend-deploy-staging"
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

