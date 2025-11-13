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

# Data Module (RDS and ElastiCache)
module "data" {
  source = "./modules/data"

  vpc_id                = module.network.vpc_id
  private_subnets       = module.network.private_subnet_ids
  ecs_security_group_id = module.compute.ecs_security_group_id
  project_name          = var.project_name
  environment           = var.environment

  # RDS Configuration
  db_engine                = var.db_engine
  db_instance_class        = var.db_instance_class
  db_name                  = var.db_name
  db_username_secret_name  = var.db_username_secret_name
  db_password_secret_name   = var.db_password_secret_name
  db_allocated_storage     = var.db_allocated_storage
  db_multi_az              = var.db_multi_az
  db_skip_final_snapshot   = var.db_skip_final_snapshot
  db_deletion_protection   = var.db_deletion_protection
  db_backup_retention_period = var.db_backup_retention_period
  db_backup_window         = var.db_backup_window
  db_maintenance_window    = var.db_maintenance_window

  # ElastiCache Configuration
  redis_node_type              = var.redis_node_type
  redis_num_cache_nodes        = var.redis_num_cache_nodes
  redis_engine_version          = var.redis_engine_version
  redis_encryption_at_rest      = var.redis_encryption_at_rest
  redis_encryption_in_transit   = var.redis_encryption_in_transit
  redis_automatic_failover_enabled = var.redis_automatic_failover_enabled
  redis_snapshot_retention_limit = var.redis_snapshot_retention_limit

  tags = var.tags
}

