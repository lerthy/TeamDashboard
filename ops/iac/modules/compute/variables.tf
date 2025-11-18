# ============================================================================
# Compute Module - Variables
# ============================================================================

variable "vpc_id" {
  description = "ID of the VPC where resources will be created"
  type        = string
}

variable "private_subnets" {
  description = "List of private subnet IDs for ECS tasks"
  type        = list(string)
}

variable "public_subnets" {
  description = "List of public subnet IDs (for target groups)"
  type        = list(string)
}

variable "ecr_image_api" {
  description = "ECR image URI for API service"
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

variable "api_cpu" {
  description = "CPU units for API service (512 = 0.5 vCPU)"
  type        = number
  default     = 512
}

variable "api_memory" {
  description = "Memory in MB for API service"
  type        = number
  default     = 1024
}

variable "api_desired_count" {
  description = "Desired number of API service tasks"
  type        = number
  default     = 2
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days"
  type        = number
  default     = 7
}

variable "tags" {
  description = "A map of tags to assign to the resources"
  type        = map(string)
  default     = {}
}

variable "api_target_group_arn" {
  description = "ARN of the API target group from ALB module"
  type        = string
  default     = null
}

variable "db_username_secret_arn" {
  description = "ARN of the database username secret in Secrets Manager"
  type        = string
  default     = null
}

variable "db_password_secret_arn" {
  description = "ARN of the database password secret in Secrets Manager"
  type        = string
  default     = null
}

variable "is_primary_region" {
  description = "Whether this is the primary region (true) or secondary warm-standby region (false)"
  type        = bool
  default     = true
}

variable "cors_origin" {
  description = "CORS origin URL for the API (frontend domain)"
  type        = string
  default     = null
}

variable "rds_endpoint" {
  description = "RDS instance endpoint (hostname)"
  type        = string
  default     = null
}

variable "rds_port" {
  description = "RDS instance port"
  type        = number
  default     = 5432
}

variable "db_name" {
  description = "Database name"
  type        = string
  default     = null
}

variable "redis_endpoint" {
  description = "Redis/ElastiCache endpoint"
  type        = string
  default     = null
}

variable "redis_port" {
  description = "Redis/ElastiCache port"
  type        = number
  default     = 6379
}

variable "jwt_secret" {
  description = "JWT secret for token signing (should be stored in Secrets Manager in production)"
  type        = string
  default     = null
  sensitive   = true
}

variable "jwt_expires_in" {
  description = "JWT token expiration time"
  type        = string
  default     = "7d"
}

variable "node_env" {
  description = "Node.js environment (development, staging, production)"
  type        = string
  default     = "production"
}

variable "api_port" {
  description = "API server port"
  type        = number
  default     = 5002
}

