# ============================================================================
# Compute Module - Variables
# ============================================================================

# Networking Variables
variable "vpc_id" {
  description = "ID of the VPC where ECS resources will be created"
  type        = string
}

variable "private_subnets" {
  description = "List of private subnet IDs for ECS tasks"
  type        = list(string)
}

variable "public_subnets" {
  description = "List of public subnet IDs (for reference, not used directly in compute module)"
  type        = list(string)
}

# Container Configuration Variables
variable "ecr_image_api" {
  description = "ECR image URI for API service"
  type        = string
}

variable "api_cpu" {
  description = "CPU units for API service (256, 512, 1024, 2048, 4096). 1024 = 1 vCPU"
  type        = number
}

variable "api_memory" {
  description = "Memory in MB for API service. Must be compatible with CPU (e.g., 512 CPU = 1024-2048 MB)"
  type        = number
}

variable "api_desired_count" {
  description = "Desired number of API service tasks"
  type        = number
}

variable "api_port" {
  description = "Port on which the API container listens"
  type        = number
  default     = 5002
}

# Logging Variables
variable "log_retention_days" {
  description = "CloudWatch log retention in days"
  type        = number
}

# ALB Integration Variables
variable "api_target_group_arn" {
  description = "ARN of the ALB target group for API service"
  type        = string
}

variable "alb_security_group_id" {
  description = "Security group ID of the ALB (for allowing inbound traffic)"
  type        = string
}

# Secrets Manager Variables
variable "db_username_secret_arn" {
  description = "ARN of the Secrets Manager secret containing database username"
  type        = string
}

variable "db_password_secret_arn" {
  description = "ARN of the Secrets Manager secret containing database password"
  type        = string
}

# Database Configuration Variables
variable "rds_endpoint" {
  description = "RDS database endpoint (hostname)"
  type        = string
}

variable "rds_port" {
  description = "RDS database port"
  type        = number
}

variable "db_name" {
  description = "Database name"
  type        = string
}

# Redis Configuration Variables
variable "redis_endpoint" {
  description = "ElastiCache Redis endpoint (hostname)"
  type        = string
}

variable "redis_port" {
  description = "ElastiCache Redis port"
  type        = number
  default     = 6379
}

variable "redis_encryption_in_transit" {
  description = "Whether ElastiCache Redis has encryption in transit enabled (requires TLS/rediss://)"
  type        = bool
  default     = true
}

# Application Configuration Variables
variable "cors_origin" {
  description = "CORS origin for API (frontend domain). Can be null if not needed"
  type        = string
  default     = null
}

variable "jwt_secret" {
  description = "JWT secret for token signing (should be stored in Secrets Manager in production)"
  type        = string
  default     = null
  sensitive   = true
}

variable "jwt_expires_in" {
  description = "JWT token expiration time (e.g., '7d', '24h')"
  type        = string
  default     = "7d"
}

variable "node_env" {
  description = "Node.js environment (e.g., 'production', 'staging', 'development')"
  type        = string
}

# Common Variables
variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment name (e.g., staging, production)"
  type        = string
  default     = "staging"
}

variable "is_primary_region" {
  description = "Whether this is the primary region deployment"
  type        = bool
  default     = false
}

variable "run_migrations_on_startup" {
  description = "Run database migrations automatically on container startup"
  type        = bool
  default     = true
}

variable "tags" {
  description = "A map of tags to assign to the resources"
  type        = map(string)
  default     = {}
}

