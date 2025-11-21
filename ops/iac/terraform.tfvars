# ============================================================================
# Terraform Variables - Example Values
# ============================================================================
# Copy this file to terraform.tfvars and update with your actual values.
# ============================================================================

# AWS Configuration
aws_region   = "us-east-1" # Current deployment region (use "us-east-1" for primary, "eu-north-1" for secondary)
project_name = "team-project-dashboard"
environment  = "staging"

# Multi-Region Warm-Standby Configuration
primary_region      = "us-east-1"
secondary_region    = "eu-north-1"
# IMPORTANT: Set to true ONLY after:
# 1. Secondary region (eu-north-1) is fully deployed
# 2. You have the secondary ALB DNS name and zone ID
# 3. You've uncommented and set secondary_region_alb_dns_name and secondary_region_alb_zone_id below
enable_multi_region = true

# Secondary Region Configuration (warm-standby)
secondary_region_desired_count = 1 # Minimal capacity for warm-standby (typically 1 task)

# Secondary Region Network (optional - defaults to same as primary if not specified)
# secondary_region_vpc_cidr = "10.1.0.0/16"
# secondary_region_public_subnets = ["10.1.1.0/24", "10.1.2.0/24"]
# secondary_region_private_subnets = ["10.1.11.0/24", "10.1.12.0/24"]
# secondary_region_azs = ["eu-north-1a", "eu-north-1b"]

# Secondary Region ALB (REQUIRED for failover routing)
# These values are outputs from the eu-north-1 region deployment
# NOTE: These contain actual resource IDs - ensure this file is in .gitignore
secondary_region_alb_dns_name = "team-project-dashboard-alb-1114412596.eu-north-1.elb.amazonaws.com"
secondary_region_alb_zone_id = "Z23TAZ6LKFMNIO"  # ALB hosted zone ID for eu-north-1

# Network Configuration
vpc_cidr = "10.0.0.0/16"

# Public Subnets - at least 2 in different AZs
public_subnets = [
  "10.0.1.0/24",
  "10.0.2.0/24"
]

# Private Subnets - at least 2 in different AZs
private_subnets = [
  "10.0.11.0/24",
  "10.0.12.0/24"
]

# Availability Zones
azs = [
  "us-east-1a",
  "us-east-1b"
]

# DNS Configuration
enable_dns_hostnames = true
enable_dns_support   = true

# NAT Gateway Configuration
enable_nat_gateway = true

# Additional Tags
tags = {
  Project     = "TeamProjectDashboard"
  ManagedBy   = "Terraform"
  Environment = "staging"
}

# Terraform Backend Configuration
# NOTE: These contain actual resource names - ensure this file is in .gitignore
terraform_state_bucket     = "lerdi-devops-project-state"
terraform_state_key        = "iac/terraform.tfstate"
terraform_state_region     = "us-east-1"
terraform_state_lock_table = "terraform-state-lock"

# Compute Configuration
# ECR Image URI - This will be updated automatically by CI/CD pipeline during build time
# Format: <account-id>.dkr.ecr.<region>.amazonaws.com/<repository-name>:<tag>
# NOTE: This contains actual account ID - ensure this file is in .gitignore
# Note: Web service is deployed to S3/CloudFront, not ECR/ECS
ecr_image_api = "103441327537.dkr.ecr.us-east-1.amazonaws.com/team-project-dashboard-api:latest"

# ECS Task Configuration
# API service configuration
api_cpu           = 512  # 0.5 vCPU
api_memory        = 1024 # 1024 MB (1 GB)
api_desired_count = 2    # Number of tasks

# CloudWatch Log Retention
log_retention_days = 7 # Log retention in days

# ============================================================================
# ECR Configuration
# ============================================================================

# Image retention and lifecycle management
ecr_image_retention_count = 10 # Number of latest images to retain

# Image scanning and security
ecr_enable_image_scanning = true # Enable vulnerability scanning on push

# Untagged image expiration
ecr_untagged_image_expiration_days = 7 # Days before untagged images expire

# Optional: KMS key ARN for encryption (if not provided, AES256 will be used)
# ecr_kms_key_arn = "arn:aws:kms:us-east-1:123456789012:key/12345678-1234-1234-1234-123456789012"

# Optional: CodeBuild role ARN (if CodeBuild is in a separate stack, leave as null)
# codebuild_role_arn = "arn:aws:iam::123456789012:role/team-project-dashboard-codebuild-role"

# ============================================================================
# Edge Layer Configuration (Route53, ACM, CloudFront, WAF)
# ============================================================================

# Domain Configuration
# Primary domain name for the website (e.g., lerdi.devops.konitron.com)
edge_domain_name = "lerdi.devops.konitron.com"

# Route53 Configuration
# Option 1: Create a new hosted zone (recommended for new domains)
edge_route53_create_hosted_zone = true

# Option 2: Use existing hosted zone by providing zone ID
# edge_route53_zone_id = "Z1234567890ABC"

# Option 3: Use existing hosted zone by looking up zone name
# edge_route53_zone_name = "lerdi.devops.konitron.com"

# ACM Certificate Configuration
# Subject Alternative Names (optional - additional domains for the certificate)
edge_acm_subject_alternative_names = []

# ACM validation method (DNS or EMAIL) - DNS is recommended
edge_acm_validation_method = "DNS"

# Wait for ACM certificate validation to complete (recommended: true)
edge_acm_wait_for_validation = true

# CloudFront Configuration
# Enable CloudFront (set to false if certificate is not yet validated)
edge_enable_cloudfront = true # Set to true after certificate is validated
# S3 bucket name for frontend static assets
# NOTE: This contains actual account ID - ensure this file is in .gitignore
edge_cloudfront_s3_bucket_name = "team-project-dashboard-web-staging-502339147589"
# Domain aliases for CloudFront (defaults to [edge_domain_name] if empty)
# edge_cloudfront_aliases = ["lerdi.devops.konitron.com"]

# WAF Configuration
edge_waf_name  = "team-project-dashboard-waf"
edge_waf_scope = "CLOUDFRONT" # Must be CLOUDFRONT for CloudFront distributions

# ============================================================================
# Data Layer Configuration (RDS and ElastiCache)
# ============================================================================

# RDS Configuration
db_engine                      = "postgres" # or "mysql"
db_instance_class              = "db.t3.micro"
db_name                        = "teamprojectdashboard"
db_username_secret_name        = "team-project-dashboard/db/username"
db_password_secret_name        = "team-project-dashboard/db/password"
db_allocated_storage           = 20
db_multi_az                    = false # Set to true for production
db_backup_retention_period     = 1     # Free tier limit (max 1 day)
rds_enable_cross_region_backup = true  # Enable for cost-optimized warm-standby

# ElastiCache Configuration
redis_node_type                                = "cache.t3.micro"
redis_num_cache_nodes                          = 1
redis_engine_version                           = "7.0"
redis_snapshot_retention_limit                 = 1    # Hourly snapshots for RPO ≤ 1h
redis_enable_cross_region_snapshot_replication = true # Enable for cost-optimized warm-standby

# ============================================================================
# ALB Configuration
# ============================================================================

alb_name                  = "team-project-dashboard-alb"
alb_api_target_port       = 5002
alb_health_check_path_api = "/health"

# ============================================================================
# Observability Configuration
# ============================================================================

# SNS Email Notifications for CloudWatch Alarms
# NOTE: This contains actual email - ensure this file is in .gitignore
sns_notification_emails = [
  "lerdi890@gmail.com"
]

# ============================================================================
# Application Configuration
# ============================================================================

# JWT Secret for API authentication
# The JWT secret is stored in AWS Secrets Manager
# Secret name: team-project-dashboard/jwt/secret
# IMPORTANT: Update the secret value in AWS Secrets Manager with a strong random secret!
# Generate a secure secret with: openssl rand -base64 32
# Then update the secret: aws secretsmanager put-secret-value --secret-id team-project-dashboard/jwt/secret --secret-string "your-actual-secret-here"
jwt_secret_name = "team-project-dashboard/jwt/secret"

