# ============================================================================
# Infrastructure Variables
# ============================================================================

variable "aws_region" {
  description = "AWS region for resources (current deployment region)"
  type        = string
}

variable "primary_region" {
  description = "Primary AWS region (us-east-1)"
  type        = string
  default     = "us-east-1"
}

variable "secondary_region" {
  description = "Secondary warm-standby AWS region (eu-north-1)"
  type        = string
  default     = "eu-north-1"
}

variable "acm_provider_region" {
  description = "AWS region for ACM provider (required for CloudFront certificates, typically us-east-1)"
  type        = string
  default     = "us-east-1"
}

variable "enable_multi_region" {
  description = "Enable multi-region warm-standby deployment"
  type        = bool
  default     = true
}

variable "secondary_region_desired_count" {
  description = "Desired ECS task count for secondary region (warm-standby, typically 1)"
  type        = number
  default     = 1
}

variable "secondary_region_vpc_cidr" {
  description = "CIDR block for secondary region VPC (defaults to same as primary)"
  type        = string
  default     = null
}

variable "secondary_region_public_subnets" {
  description = "List of CIDR blocks for secondary region public subnets (defaults to same as primary)"
  type        = list(string)
  default     = null
}

variable "secondary_region_private_subnets" {
  description = "List of CIDR blocks for secondary region private subnets (defaults to same as primary)"
  type        = list(string)
  default     = null
}

variable "secondary_region_azs" {
  description = "List of availability zones for secondary region (defaults to same pattern as primary)"
  type        = list(string)
  default     = null
}

variable "secondary_region_alb_dns_name" {
  description = "DNS name of the secondary region ALB (for failover routing, set after secondary region is deployed)"
  type        = string
  default     = null
}

variable "secondary_region_alb_zone_id" {
  description = "Hosted zone ID of the secondary region ALB (for failover routing, set after secondary region is deployed)"
  type        = string
  default     = null
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment name (e.g., staging, production)"
  type        = string
  default     = "staging"
}

# Network Variables
variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
}

variable "public_subnets" {
  description = "List of CIDR blocks for public subnets"
  type        = list(string)
}

variable "private_subnets" {
  description = "List of CIDR blocks for private subnets"
  type        = list(string)
}

variable "azs" {
  description = "List of availability zones to use"
  type        = list(string)
}

variable "enable_dns_hostnames" {
  description = "Enable DNS hostnames in the VPC"
  type        = bool
  default     = true
}

variable "enable_dns_support" {
  description = "Enable DNS support in the VPC"
  type        = bool
  default     = true
}

variable "enable_nat_gateway" {
  description = "Enable NAT Gateway for private subnets"
  type        = bool
  default     = true
}

variable "tags" {
  description = "A map of tags to assign to the resources"
  type        = map(string)
  default     = {}
}

# Backend Configuration Variables (for reference/documentation)
# These are used via backend-config during terraform init
variable "terraform_state_bucket" {
  description = "S3 bucket name for Terraform state storage"
  type        = string
}

variable "terraform_state_key" {
  description = "S3 key path for Terraform state file"
  type        = string
  default     = "iac/terraform.tfstate"
}

variable "terraform_state_region" {
  description = "AWS region for Terraform state bucket (primary region)"
  type        = string
}

variable "terraform_state_lock_table" {
  description = "DynamoDB table name for Terraform state locking"
  type        = string
}

# Compute Variables
variable "ecr_image_api" {
  description = "ECR image URI for API service"
  type        = string
}

variable "api_cpu" {
  description = "CPU units for API service (512 = 0.5 vCPU). Must be set in terraform.tfvars"
  type        = number
}

variable "api_memory" {
  description = "Memory in MB for API service. Must be set in terraform.tfvars"
  type        = number
}

variable "api_desired_count" {
  description = "Desired number of API service tasks. Must be set in terraform.tfvars"
  type        = number
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days. Must be set in terraform.tfvars"
  type        = number
}

# ECR Variables
variable "ecr_image_retention_count" {
  description = "Number of latest images to retain in each ECR repository"
  type        = number
}

variable "ecr_kms_key_arn" {
  description = "KMS key ARN for ECR repository encryption. If not provided, AES256 encryption will be used"
  type        = string
  default     = null
}

variable "ecr_enable_image_scanning" {
  description = "Enable image scanning on push for vulnerability checks"
  type        = bool
  default     = true
}

variable "ecr_untagged_image_expiration_days" {
  description = "Number of days before untagged images expire in ECR repositories"
  type        = number
  default     = 7
}

variable "codebuild_role_arn" {
  description = "ARN of the CodeBuild role for ECR repository policies. Optional - can be left null if CodeBuild is in a separate stack"
  type        = string
  default     = null
}

# Data Layer Variables (RDS and ElastiCache)
variable "db_engine" {
  description = "Database engine (postgres or mysql). Must be set in terraform.tfvars"
  type        = string
  validation {
    condition     = contains(["postgres", "mysql"], var.db_engine)
    error_message = "db_engine must be either 'postgres' or 'mysql'."
  }
}

variable "db_instance_class" {
  description = "RDS instance class (e.g., db.t3.micro, db.t3.small). Must be set in terraform.tfvars"
  type        = string
}

variable "db_name" {
  description = "Initial database name. Must be set in terraform.tfvars"
  type        = string
}

variable "db_username_secret_name" {
  description = "AWS Secrets Manager secret name for database username. Must be set in terraform.tfvars"
  type        = string
}

variable "db_password_secret_name" {
  description = "AWS Secrets Manager secret name for database password. Must be set in terraform.tfvars"
  type        = string
}

variable "jwt_secret_name" {
  description = "AWS Secrets Manager secret name for JWT secret. Must be set in terraform.tfvars"
  type        = string
  default     = null
}

variable "db_allocated_storage" {
  description = "RDS allocated storage in GB. Must be set in terraform.tfvars"
  type        = number
}

variable "db_multi_az" {
  description = "Enable multi-AZ deployment for RDS"
  type        = bool
  default     = false
}

variable "db_skip_final_snapshot" {
  description = "Skip final snapshot on RDS deletion"
  type        = bool
  default     = false
}

variable "db_deletion_protection" {
  description = "Enable deletion protection for RDS"
  type        = bool
  default     = true
}

variable "db_backup_retention_period" {
  description = "Number of days to retain automated backups"
  type        = number
  default     = 7
}

variable "db_backup_window" {
  description = "Preferred backup window (UTC)"
  type        = string
  default     = "03:00-04:00"
}

variable "db_maintenance_window" {
  description = "Preferred maintenance window (UTC)"
  type        = string
  default     = "mon:04:00-mon:05:00"
}

variable "redis_node_type" {
  description = "ElastiCache node type (e.g., cache.t3.micro, cache.t3.small). Must be set in terraform.tfvars"
  type        = string
}

variable "redis_num_cache_nodes" {
  description = "Number of cache nodes in the ElastiCache cluster"
  type        = number
  default     = 1
}

variable "redis_engine_version" {
  description = "Redis engine version (use 'latest' for latest available)"
  type        = string
  default     = "7.0"
}

variable "redis_encryption_at_rest" {
  description = "Enable encryption at rest for ElastiCache"
  type        = bool
  default     = true
}

variable "redis_encryption_in_transit" {
  description = "Enable encryption in transit for ElastiCache"
  type        = bool
  default     = true
}

variable "redis_automatic_failover_enabled" {
  description = "Enable automatic failover for ElastiCache (requires num_cache_nodes >= 2)"
  type        = bool
  default     = false
}

variable "redis_snapshot_retention_limit" {
  description = "Number of days to retain automatic snapshots"
  type        = number
  default     = 0
}

variable "rds_enable_cross_region_backup" {
  description = "Enable cross-region backup replication for RDS (cost-optimized warm-standby)"
  type        = bool
  default     = true
}

variable "redis_enable_cross_region_snapshot_replication" {
  description = "Enable cross-region snapshot replication for ElastiCache (cost-optimized warm-standby)"
  type        = bool
  default     = true
}

# ============================================================================
# Edge Layer Variables (CloudFront, WAF, Route53, ACM)
# ============================================================================

variable "edge_domain_name" {
  description = "Primary domain name for the edge layer. Must be set in terraform.tfvars"
  type        = string
}

variable "edge_alb_domain_name" {
  description = "ALB domain name from compute layer (DEPRECATED - now automatically set from ALB module output). Kept for backward compatibility."
  type        = string
  default     = null
}

# ACM Variables
variable "edge_acm_subject_alternative_names" {
  description = "List of subject alternative names for ACM certificate"
  type        = list(string)
  default     = []
}

variable "edge_acm_validation_method" {
  description = "ACM certificate validation method (DNS or EMAIL)"
  type        = string
  default     = "DNS"
  validation {
    condition     = contains(["DNS", "EMAIL"], var.edge_acm_validation_method)
    error_message = "edge_acm_validation_method must be either 'DNS' or 'EMAIL'."
  }
}

variable "edge_acm_wait_for_validation" {
  description = "Whether to wait for ACM certificate validation to complete"
  type        = bool
  default     = false
}

# Route53 Variables
variable "edge_route53_zone_id" {
  description = "Route53 hosted zone ID. Optional - will be looked up using edge_route53_zone_name if not provided and edge_route53_create_hosted_zone is false"
  type        = string
  default     = null
}

variable "edge_route53_zone_name" {
  description = "Route53 hosted zone name for data source lookup (used when edge_route53_create_hosted_zone is false and edge_route53_zone_id is null)"
  type        = string
  default     = null
}

variable "edge_route53_create_hosted_zone" {
  description = "Whether to create a new Route53 hosted zone"
  type        = bool
  default     = false
}

# WAF Variables
variable "edge_waf_name" {
  description = "Name for the WAF WebACL. Must be set in terraform.tfvars"
  type        = string
}

variable "edge_waf_scope" {
  description = "Scope of the WAF WebACL (CLOUDFRONT or REGIONAL)"
  type        = string
  default     = "CLOUDFRONT"
  validation {
    condition     = contains(["CLOUDFRONT", "REGIONAL"], var.edge_waf_scope)
    error_message = "edge_waf_scope must be either 'CLOUDFRONT' or 'REGIONAL'."
  }
}

variable "edge_waf_managed_rule_groups" {
  description = "List of managed rule group configurations for WAF"
  type = list(object({
    name           = string
    vendor_name    = optional(string, "AWS")
    priority       = optional(number)
    excluded_rules = optional(list(string), [])
  }))
  default = []
}

variable "edge_waf_enable_bot_control" {
  description = "Enable AWS Managed Rules Bot Control rule set"
  type        = bool
  default     = false
}

variable "edge_waf_enable_common_rules" {
  description = "Enable AWS Managed Rules Common Rule Set (SQL injection, XSS, etc.)"
  type        = bool
  default     = true
}

variable "edge_waf_enable_known_bad_inputs" {
  description = "Enable AWS Managed Rules Known Bad Inputs Rule Set"
  type        = bool
  default     = true
}

variable "edge_waf_enable_linux_rules" {
  description = "Enable AWS Managed Rules Linux Rule Set"
  type        = bool
  default     = true
}

variable "edge_waf_enable_unix_rules" {
  description = "Enable AWS Managed Rules Unix Rule Set"
  type        = bool
  default     = true
}

variable "edge_waf_custom_rules" {
  description = "List of custom rule configurations for WAF"
  type = list(object({
    name      = string
    priority  = number
    statement = any
    action    = string
    visibility_config = object({
      cloudwatch_metrics_enabled = bool
      metric_name                = string
      sampled_requests_enabled   = bool
    })
  }))
  default = []
}

# CloudFront Variables
variable "edge_enable_cloudfront" {
  description = "Whether to create CloudFront distribution (set to false if certificate is not yet validated)"
  type        = bool
  default     = true
}

variable "edge_cloudfront_log_bucket_name" {
  description = "S3 bucket name for CloudFront access logs. Must reference an existing bucket. Only used if edge_cloudfront_enable_logging is true."
  type        = string
  default     = null
}

variable "edge_cloudfront_enable_logging" {
  description = "Whether to enable CloudFront access logging. If true, edge_cloudfront_log_bucket_name must be set to an existing bucket."
  type        = bool
  default     = false
}

variable "edge_cloudfront_default_root_object" {
  description = "Default root object for CloudFront distribution"
  type        = string
  default     = "index.html"
}

variable "edge_cloudfront_price_class" {
  description = "Price class for CloudFront distribution (PriceClass_All, PriceClass_200, PriceClass_100)"
  type        = string
  default     = "PriceClass_100"
  validation {
    condition     = contains(["PriceClass_All", "PriceClass_200", "PriceClass_100"], var.edge_cloudfront_price_class)
    error_message = "edge_cloudfront_price_class must be one of: PriceClass_All, PriceClass_200, PriceClass_100."
  }
}

variable "edge_cloudfront_enabled" {
  description = "Whether the CloudFront distribution is enabled"
  type        = bool
  default     = true
}

variable "edge_cloudfront_comment" {
  description = "Comment for CloudFront distribution"
  type        = string
  default     = null
}

variable "edge_cloudfront_http_version" {
  description = "Maximum HTTP version for CloudFront (http1.1, http2, http2and3, http3)"
  type        = string
  default     = "http2"
  validation {
    condition     = contains(["http1.1", "http2", "http2and3", "http3"], var.edge_cloudfront_http_version)
    error_message = "edge_cloudfront_http_version must be one of: http1.1, http2, http2and3, http3."
  }
}

variable "edge_cloudfront_is_ipv6_enabled" {
  description = "Whether IPv6 is enabled for CloudFront"
  type        = bool
  default     = true
}

variable "edge_cloudfront_viewer_protocol_policy" {
  description = "Viewer protocol policy for CloudFront (allow-all, https-only, redirect-to-https)"
  type        = string
  default     = "redirect-to-https"
  validation {
    condition     = contains(["allow-all", "https-only", "redirect-to-https"], var.edge_cloudfront_viewer_protocol_policy)
    error_message = "edge_cloudfront_viewer_protocol_policy must be one of: allow-all, https-only, redirect-to-https."
  }
}

variable "edge_cloudfront_allowed_methods" {
  description = "Allowed HTTP methods for CloudFront"
  type        = list(string)
  default     = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
}

variable "edge_cloudfront_cached_methods" {
  description = "Cached HTTP methods for CloudFront"
  type        = list(string)
  default     = ["GET", "HEAD"]
}

variable "edge_cloudfront_min_ttl" {
  description = "Minimum TTL for CloudFront cache (in seconds)"
  type        = number
  default     = 0
}

variable "edge_cloudfront_default_ttl" {
  description = "Default TTL for CloudFront cache (in seconds)"
  type        = number
  default     = 3600
}

variable "edge_cloudfront_max_ttl" {
  description = "Maximum TTL for CloudFront cache (in seconds)"
  type        = number
  default     = 86400
}

variable "edge_cloudfront_compress" {
  description = "Whether to compress content in CloudFront"
  type        = bool
  default     = true
}

variable "edge_cloudfront_s3_bucket_name" {
  description = "S3 bucket name for frontend static assets (optional - if not provided, only ALB origin will be used)"
  type        = string
  default     = null
}

variable "edge_cloudfront_aliases" {
  description = "List of domain aliases (CNAMEs) for the CloudFront distribution. If empty, defaults to [edge_domain_name]"
  type        = list(string)
  default     = []
}

# ============================================================================
# ALB Variables
# ============================================================================

variable "alb_name" {
  description = "Name for the Application Load Balancer. Must be set in terraform.tfvars"
  type        = string
}

variable "alb_api_target_port" {
  description = "Port for API target group. Must be set in terraform.tfvars"
  type        = number
}

variable "alb_health_check_path_api" {
  description = "Health check path for API service. Must be set in terraform.tfvars"
  type        = string
}

variable "alb_internal" {
  description = "Whether the ALB is internal (false = internet-facing)"
  type        = bool
  default     = false
}

variable "alb_enable_deletion_protection" {
  description = "Enable deletion protection for ALB"
  type        = bool
  default     = false
}

variable "alb_idle_timeout" {
  description = "Idle timeout in seconds for ALB"
  type        = number
  default     = 60
}

variable "alb_enable_http2" {
  description = "Enable HTTP/2 for ALB"
  type        = bool
  default     = true
}

variable "alb_enable_cross_zone_load_balancing" {
  description = "Enable cross-zone load balancing for ALB"
  type        = bool
  default     = true
}

variable "alb_health_check_interval" {
  description = "Health check interval in seconds"
  type        = number
  default     = 30
}

variable "alb_health_check_timeout" {
  description = "Health check timeout in seconds"
  type        = number
  default     = 5
}

variable "alb_health_check_healthy_threshold" {
  description = "Number of consecutive successful health checks required"
  type        = number
  default     = 2
}

variable "alb_health_check_unhealthy_threshold" {
  description = "Number of consecutive failed health checks required"
  type        = number
  default     = 3
}

variable "alb_deregistration_delay" {
  description = "Deregistration delay in seconds"
  type        = number
  default     = 30
}

variable "alb_enable_access_logs" {
  description = "Enable ALB access logs"
  type        = bool
  default     = false
}

variable "alb_access_logs_bucket" {
  description = "S3 bucket name for ALB access logs"
  type        = string
  default     = null
}

variable "alb_access_logs_prefix" {
  description = "S3 bucket prefix for ALB access logs"
  type        = string
  default     = null
}

# ============================================================================
# Observability Variables
# ============================================================================

variable "enable_observability" {
  description = "Enable observability module (CloudWatch dashboards and alarms)"
  type        = bool
  default     = true
}

variable "sns_topic_arn" {
  description = "ARN of the SNS topic for alarm notifications (optional, will create if not provided and create_sns_topic is true)"
  type        = string
  default     = null
}

variable "create_sns_topic" {
  description = "Create SNS topic for alarm notifications (if false, sns_topic_arn must be provided)"
  type        = bool
  default     = true
}

variable "sns_notification_emails" {
  description = "List of email addresses to subscribe to SNS topic for alarm notifications"
  type        = list(string)
  default     = []
}

variable "enable_cpu_alarms" {
  description = "Enable CPU utilization alarms"
  type        = bool
  default     = true
}

variable "enable_memory_alarms" {
  description = "Enable memory utilization alarms"
  type        = bool
  default     = true
}

variable "enable_error_rate_alarms" {
  description = "Enable error rate alarms"
  type        = bool
  default     = true
}

variable "enable_rds_alarms" {
  description = "Enable RDS-specific alarms"
  type        = bool
  default     = true
}

variable "enable_elasticache_alarms" {
  description = "Enable ElastiCache-specific alarms"
  type        = bool
  default     = true
}

variable "cpu_threshold" {
  description = "CPU utilization threshold percentage for alarms"
  type        = number
  default     = 80
}

variable "memory_threshold" {
  description = "Memory utilization threshold percentage for alarms"
  type        = number
  default     = 80
}

variable "error_rate_threshold" {
  description = "Error rate threshold (errors per minute) for alarms"
  type        = number
  default     = 10
}

variable "rds_cpu_threshold" {
  description = "RDS CPU utilization threshold percentage"
  type        = number
  default     = 80
}

variable "rds_connection_threshold" {
  description = "RDS connection count threshold"
  type        = number
  default     = 80
}

variable "elasticache_cpu_threshold" {
  description = "ElastiCache CPU utilization threshold percentage"
  type        = number
  default     = 80
}

variable "elasticache_memory_threshold" {
  description = "ElastiCache memory utilization threshold percentage"
  type        = number
  default     = 90
}

variable "alarm_evaluation_periods" {
  description = "Number of periods to evaluate for alarms"
  type        = number
  default     = 2
}

variable "alarm_period" {
  description = "Period in seconds for alarm evaluation"
  type        = number
  default     = 300
}

variable "alarm_statistic" {
  description = "Statistic to use for alarms (Average, Sum, Maximum, Minimum)"
  type        = string
  default     = "Average"
  validation {
    condition     = contains(["Average", "Sum", "Maximum", "Minimum"], var.alarm_statistic)
    error_message = "alarm_statistic must be one of: Average, Sum, Maximum, Minimum."
  }
}

# JWT Configuration
variable "jwt_expires_in" {
  description = "JWT token expiration time"
  type        = string
  default     = "7d"
}

