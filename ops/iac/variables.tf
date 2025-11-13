# ============================================================================
# Infrastructure Variables
# ============================================================================

variable "aws_region" {
  description = "AWS region for resources"
  type        = string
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
variable "ecr_image_web" {
  description = "ECR image URI for web service"
  type        = string
}

variable "ecr_image_api" {
  description = "ECR image URI for API service"
  type        = string
}

variable "web_cpu" {
  description = "CPU units for web service (256 = 0.25 vCPU). Must be set in terraform.tfvars"
  type        = number
}

variable "web_memory" {
  description = "Memory in MB for web service. Must be set in terraform.tfvars"
  type        = number
}

variable "api_cpu" {
  description = "CPU units for API service (512 = 0.5 vCPU). Must be set in terraform.tfvars"
  type        = number
}

variable "api_memory" {
  description = "Memory in MB for API service. Must be set in terraform.tfvars"
  type        = number
}

variable "web_desired_count" {
  description = "Desired number of web service tasks. Must be set in terraform.tfvars"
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

