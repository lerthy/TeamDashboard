# ============================================================================
# Main Infrastructure Configuration
# ============================================================================
# This file integrates the network module and sets up the provider
# configuration for multi-region deployment.
# ============================================================================

# AWS Provider Configuration
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  }
}

# Network Module
module "network" {
  source = "./modules/network"

  vpc_cidr             = var.vpc_cidr
  public_subnets       = var.public_subnets
  private_subnets      = var.private_subnets
  azs                  = var.azs
  project_name         = var.project_name
  enable_dns_hostnames = var.enable_dns_hostnames
  enable_dns_support   = var.enable_dns_support
  enable_nat_gateway   = var.enable_nat_gateway
  tags                 = var.tags
}

# Compute Module
module "compute" {
  source = "./modules/compute"

  vpc_id             = module.network.vpc_id
  private_subnets    = module.network.private_subnet_ids
  public_subnets     = module.network.public_subnet_ids
  ecr_image_web      = var.ecr_image_web
  ecr_image_api      = var.ecr_image_api
  project_name       = var.project_name
  environment        = var.environment
  web_cpu            = var.web_cpu
  web_memory         = var.web_memory
  api_cpu            = var.api_cpu
  api_memory         = var.api_memory
  web_desired_count  = var.web_desired_count
  api_desired_count  = var.api_desired_count
  log_retention_days = var.log_retention_days
  tags               = var.tags
}

# ECR Module
module "ecr" {
  source = "./modules/ecr"

  project_name                  = var.project_name
  environment                   = var.environment
  image_retention_count         = var.ecr_image_retention_count
  kms_key_arn                  = var.ecr_kms_key_arn
  ecs_task_execution_role_arn  = module.compute.ecs_task_execution_role_arn
  codebuild_role_arn           = var.codebuild_role_arn
  enable_image_scanning         = var.ecr_enable_image_scanning
  untagged_image_expiration_days = var.ecr_untagged_image_expiration_days
  tags                         = var.tags
}

