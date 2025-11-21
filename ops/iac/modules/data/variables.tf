# ============================================================================
# Data Module - Variables
# ============================================================================

variable "vpc_id" {
  description = "ID of the VPC where resources will be created"
  type        = string
}

variable "private_subnets" {
  description = "List of private subnet IDs for RDS and ElastiCache"
  type        = list(string)
}

variable "ecs_security_group_id" {
  description = "ID of the ECS security group for allowing database access"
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

# RDS Variables
variable "db_engine" {
  description = "Database engine (postgres or mysql)"
  type        = string
  validation {
    condition     = contains(["postgres", "mysql"], var.db_engine)
    error_message = "db_engine must be either 'postgres' or 'mysql'."
  }
}

variable "db_instance_class" {
  description = "RDS instance class (e.g., db.t3.micro, db.t3.small)"
  type        = string
}

variable "db_name" {
  description = "Initial database name"
  type        = string
}

variable "db_username_secret_name" {
  description = "AWS Secrets Manager secret name for database username"
  type        = string
}

variable "db_password_secret_name" {
  description = "AWS Secrets Manager secret name for database password"
  type        = string
}

variable "jwt_secret_name" {
  description = "AWS Secrets Manager secret name for JWT secret"
  type        = string
  default     = null
}

variable "db_allocated_storage" {
  description = "RDS allocated storage in GB"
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

# ElastiCache Variables
variable "redis_node_type" {
  description = "ElastiCache node type (e.g., cache.t3.micro, cache.t3.small)"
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

variable "tags" {
  description = "A map of tags to assign to the resources"
  type        = map(string)
  default     = {}
}

variable "is_primary_region" {
  description = "Whether this is the primary region (true) or secondary warm-standby region (false)"
  type        = bool
  default     = true
}

variable "primary_region_rds_arn" {
  description = "ARN of the primary region RDS instance (for cross-region backup replication)"
  type        = string
  default     = null
}

variable "primary_region_elasticache_replication_group_id" {
  description = "Replication group ID of primary region ElastiCache (for snapshot replication)"
  type        = string
  default     = null
}

variable "secondary_region" {
  description = "Secondary region name for backup replication"
  type        = string
  default     = null
}

variable "primary_region" {
  description = "Primary region name (used for restore lambda functions)"
  type        = string
}

variable "enable_cross_region_backup_replication" {
  description = "Enable cross-region backup replication for RDS"
  type        = bool
  default     = true
}

variable "enable_cross_region_snapshot_replication" {
  description = "Enable cross-region snapshot replication for ElastiCache"
  type        = bool
  default     = true
}

