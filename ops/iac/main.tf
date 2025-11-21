# ============================================================================
# Main Infrastructure Configuration
# ============================================================================
# This file integrates the network module and sets up the provider
# configuration for multi-region deployment.
# ============================================================================

# AWS Provider Configuration
provider "aws" {
  region = var.aws_region

  # Add retry configuration for ECS operations to handle eventual consistency
  retry_mode  = "adaptive"
  max_retries = 10

  default_tags {
    tags = {
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  }
}

# AWS Provider for us-east-1 (required for ACM certificates used by CloudFront)
provider "aws" {
  alias  = "us_east_1"
  region = var.acm_provider_region

  # Add retry configuration for ECS operations to handle eventual consistency
  retry_mode  = "adaptive"
  max_retries = 10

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

# Compute Module (creates ECS security group needed by ALB)
# Note: ECS services will be created without load balancers initially,
# then updated after ALB target groups are available
module "compute" {
  source = "./modules/compute"

  vpc_id             = module.network.vpc_id
  private_subnets    = module.network.private_subnet_ids
  public_subnets     = module.network.public_subnet_ids
  ecr_image_api      = var.ecr_image_api
  project_name       = var.project_name
  environment        = var.environment
  api_cpu            = var.api_cpu
  api_memory         = var.api_memory
  api_desired_count  = var.aws_region == var.primary_region ? var.api_desired_count : var.secondary_region_desired_count
  log_retention_days = var.log_retention_days
  tags               = var.tags
  is_primary_region  = var.aws_region == var.primary_region

  # ALB target groups
  # Web is served via S3/CloudFront, not through ALB
  api_target_group_arn   = module.alb.api_target_group_arn
  alb_security_group_id  = module.alb.alb_security_group_id

  # Secrets Manager ARNs for IAM policy restriction
  db_username_secret_arn = module.data.db_username_secret_arn
  db_password_secret_arn = module.data.db_password_secret_arn
  jwt_secret_arn         = module.data.jwt_secret_arn

  # CORS origin for API (frontend domain)
  cors_origin = var.edge_domain_name != null && var.edge_domain_name != "" ? "https://${var.edge_domain_name}" : null

  # Database configuration
  rds_endpoint = module.data.rds_address
  rds_port     = module.data.rds_port
  db_name      = var.db_name

  # Redis configuration
  redis_endpoint             = module.data.elasticache_primary_endpoint
  redis_port                 = module.data.elasticache_port
  redis_encryption_in_transit = var.redis_encryption_in_transit

  # JWT configuration (now using Secrets Manager)
  jwt_expires_in = var.jwt_expires_in
  node_env       = var.environment == "production" ? "production" : "staging"
  api_port       = 5002
}

# ALB Module (Application Load Balancer)
module "alb" {
  source = "./modules/alb"

  vpc_id                = module.network.vpc_id
  public_subnets        = module.network.public_subnet_ids
  alb_name              = var.alb_name
  acm_certificate_arn   = null # Will be updated after edge module creates ACM certificate
  api_target_port       = var.alb_api_target_port
  health_check_path_api = var.alb_health_check_path_api
  # Temporarily commented to break circular dependency - not actually used in ALB module
  # ecs_security_group_id = module.compute.ecs_security_group_id
  ecs_security_group_id = null # Not used in ALB module, can be null
  project_name          = var.project_name
  environment           = var.environment
  tags                  = var.tags

  # Optional ALB Configuration
  alb_internal                         = var.alb_internal
  alb_enable_deletion_protection       = var.alb_enable_deletion_protection
  alb_idle_timeout                     = var.alb_idle_timeout
  alb_enable_http2                     = var.alb_enable_http2
  alb_enable_cross_zone_load_balancing = var.alb_enable_cross_zone_load_balancing
  health_check_interval                = var.alb_health_check_interval
  health_check_timeout                 = var.alb_health_check_timeout
  health_check_healthy_threshold       = var.alb_health_check_healthy_threshold
  health_check_unhealthy_threshold     = var.alb_health_check_unhealthy_threshold
  deregistration_delay                 = var.alb_deregistration_delay
  enable_access_logs                   = var.alb_enable_access_logs
  access_logs_bucket                   = var.alb_access_logs_bucket
  access_logs_prefix                   = var.alb_access_logs_prefix

  depends_on = [
    module.network
  ]
}

# Note: Compute module depends on ALB target groups, but ALB depends on compute for security group.
# This creates a circular dependency that Terraform will resolve by creating resources in the correct order.
# ECS services will be updated in a subsequent apply once ALB target groups are available.


# ECR Module
module "ecr" {
  source = "./modules/ecr"

  project_name                   = var.project_name
  environment                    = var.environment
  image_retention_count          = var.ecr_image_retention_count
  kms_key_arn                    = var.ecr_kms_key_arn
  ecs_task_execution_role_arn    = module.compute.ecs_task_execution_role_arn
  codebuild_role_arn             = var.codebuild_role_arn
  enable_image_scanning          = var.ecr_enable_image_scanning
  untagged_image_expiration_days = var.ecr_untagged_image_expiration_days
  tags                           = var.tags

  # ECR Replication (only in primary region)
  enable_replication  = var.enable_multi_region && var.aws_region == var.primary_region
  replication_regions = var.enable_multi_region && var.aws_region == var.primary_region ? [var.secondary_region] : []
}

# Data Module (RDS and ElastiCache)
module "data" {
  source = "./modules/data"

  vpc_id                = module.network.vpc_id
  private_subnets       = module.network.private_subnet_ids
  ecs_security_group_id = module.compute.ecs_security_group_id
  project_name          = var.project_name
  environment           = var.environment
  is_primary_region      = var.aws_region == var.primary_region
  primary_region         = var.primary_region
  secondary_region       = var.secondary_region

  # RDS Configuration
  db_engine                  = var.db_engine
  db_instance_class          = var.db_instance_class
  db_name                    = var.db_name
  db_username_secret_name    = var.db_username_secret_name
  db_password_secret_name    = var.db_password_secret_name
  jwt_secret_name            = var.jwt_secret_name
  db_allocated_storage       = var.db_allocated_storage
  db_multi_az                = var.db_multi_az
  db_skip_final_snapshot     = var.db_skip_final_snapshot
  db_deletion_protection     = var.db_deletion_protection
  db_backup_retention_period = var.db_backup_retention_period
  db_backup_window           = var.db_backup_window
  db_maintenance_window      = var.db_maintenance_window

  # ElastiCache Configuration
  redis_node_type                  = var.redis_node_type
  redis_num_cache_nodes            = var.redis_num_cache_nodes
  redis_engine_version             = var.redis_engine_version
  redis_encryption_at_rest         = var.redis_encryption_at_rest
  redis_encryption_in_transit      = var.redis_encryption_in_transit
  redis_automatic_failover_enabled = var.redis_automatic_failover_enabled
  redis_snapshot_retention_limit   = var.redis_snapshot_retention_limit

  # Cross-region backup/snapshot replication (cost-optimized warm-standby)
  enable_cross_region_backup_replication   = var.rds_enable_cross_region_backup
  enable_cross_region_snapshot_replication = var.redis_enable_cross_region_snapshot_replication

  tags = var.tags
}

# Edge Module (CloudFront, WAF, Route53, ACM)
module "edge" {
  source = "./modules/edge"

  providers = {
    aws.us_east_1 = aws.us_east_1
  }

  domain_name     = var.edge_domain_name
  alb_domain_name = module.alb.alb_dns_name
  project_name    = var.project_name
  environment     = var.environment
  tags            = var.tags

  # ACM Configuration
  subject_alternative_names = var.edge_acm_subject_alternative_names
  acm_validation_method     = var.edge_acm_validation_method
  acm_wait_for_validation   = var.edge_acm_wait_for_validation

  # Route53 Configuration
  route53_zone_id            = var.edge_route53_zone_id
  route53_zone_name          = var.edge_route53_zone_name
  route53_create_hosted_zone = var.edge_route53_create_hosted_zone

  # WAF Configuration
  waf_name                    = var.edge_waf_name
  waf_scope                   = var.edge_waf_scope
  waf_managed_rule_groups     = var.edge_waf_managed_rule_groups
  waf_enable_bot_control      = var.edge_waf_enable_bot_control
  waf_enable_common_rules     = var.edge_waf_enable_common_rules
  waf_enable_known_bad_inputs = var.edge_waf_enable_known_bad_inputs
  waf_enable_linux_rules      = var.edge_waf_enable_linux_rules
  waf_enable_unix_rules       = var.edge_waf_enable_unix_rules
  waf_custom_rules            = var.edge_waf_custom_rules

  # CloudFront Configuration
  enable_cloudfront                 = var.edge_enable_cloudfront
  cloudfront_aliases                = var.edge_cloudfront_aliases
  cloudfront_log_bucket_name        = var.edge_cloudfront_log_bucket_name
  cloudfront_enable_logging         = var.edge_cloudfront_enable_logging
  cloudfront_default_root_object    = var.edge_cloudfront_default_root_object
  cloudfront_price_class            = var.edge_cloudfront_price_class
  cloudfront_enabled                = var.edge_cloudfront_enabled
  cloudfront_comment                = var.edge_cloudfront_comment
  cloudfront_http_version           = var.edge_cloudfront_http_version
  cloudfront_is_ipv6_enabled        = var.edge_cloudfront_is_ipv6_enabled
  cloudfront_viewer_protocol_policy = var.edge_cloudfront_viewer_protocol_policy
  cloudfront_allowed_methods        = var.edge_cloudfront_allowed_methods
  cloudfront_cached_methods         = var.edge_cloudfront_cached_methods
  cloudfront_min_ttl                = var.edge_cloudfront_min_ttl
  cloudfront_default_ttl            = var.edge_cloudfront_default_ttl
  cloudfront_max_ttl                = var.edge_cloudfront_max_ttl
  cloudfront_compress               = var.edge_cloudfront_compress
  cloudfront_s3_bucket_name         = var.edge_cloudfront_s3_bucket_name

  # Failover routing configuration (only in primary region, requires secondary ALB info)
  enable_failover_routing = var.enable_multi_region && var.aws_region == var.primary_region
  primary_alb_dns_name    = var.aws_region == var.primary_region ? module.alb.alb_dns_name : ""
  primary_alb_zone_id     = var.aws_region == var.primary_region ? module.alb.alb_zone_id : ""
  # Note: Secondary ALB DNS name and zone ID should be provided via variables
  # after secondary region is deployed, or retrieved via data sources
  secondary_alb_dns_name = var.secondary_region_alb_dns_name != null ? var.secondary_region_alb_dns_name : ""
  secondary_alb_zone_id  = var.secondary_region_alb_zone_id != null ? var.secondary_region_alb_zone_id : ""
  health_check_path      = var.alb_health_check_path_api

  depends_on = [
    module.alb
  ]
}

# Observability Module (CloudWatch Dashboards and Alarms)
module "observability" {
  count  = var.enable_observability ? 1 : 0
  source = "./modules/observability"

  project_name = var.project_name
  environment  = var.environment
  tags         = var.tags

  # ECS Resources
  ecs_cluster_name     = module.compute.cluster_name
  ecs_cluster_arn      = module.compute.cluster_arn
  ecs_service_api_name = module.compute.api_service_name

  # ALB Resources
  alb_arn                         = module.alb.alb_arn
  alb_target_group_api_arn_suffix = split("/", module.alb.api_target_group_arn)[length(split("/", module.alb.api_target_group_arn)) - 1]

  # RDS Resources
  rds_instance_id    = module.data.rds_id
  rds_instance_class = var.db_instance_class

  # ElastiCache Resources
  elasticache_replication_group_id = module.data.elasticache_replication_group_id
  elasticache_cache_cluster_id     = module.data.elasticache_cache_cluster_id

  # SNS Topic
  sns_topic_arn           = var.sns_topic_arn
  create_sns_topic        = var.create_sns_topic
  sns_notification_emails = var.sns_notification_emails

  # Alarm Configuration
  enable_cpu_alarms            = var.enable_cpu_alarms
  enable_memory_alarms         = var.enable_memory_alarms
  enable_error_rate_alarms     = var.enable_error_rate_alarms
  enable_rds_alarms            = var.enable_rds_alarms
  enable_elasticache_alarms    = var.enable_elasticache_alarms
  cpu_threshold                = var.cpu_threshold
  memory_threshold             = var.memory_threshold
  error_rate_threshold         = var.error_rate_threshold
  rds_cpu_threshold            = var.rds_cpu_threshold
  rds_connection_threshold     = var.rds_connection_threshold
  elasticache_cpu_threshold    = var.elasticache_cpu_threshold
  elasticache_memory_threshold = var.elasticache_memory_threshold
  alarm_evaluation_periods     = var.alarm_evaluation_periods
  alarm_period                 = var.alarm_period
  alarm_statistic              = var.alarm_statistic

  depends_on = [
    module.compute,
    module.alb,
    module.data
  ]
}

