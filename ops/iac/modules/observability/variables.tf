# ============================================================================
# Observability Module - Variables
# ============================================================================

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment name (e.g., staging, production)"
  type        = string
}

variable "tags" {
  description = "A map of tags to assign to the resources"
  type        = map(string)
  default     = {}
}

# ECS Resources
variable "ecs_cluster_name" {
  description = "Name of the ECS cluster"
  type        = string
}

variable "ecs_cluster_arn" {
  description = "ARN of the ECS cluster"
  type        = string
}

variable "ecs_service_api_name" {
  description = "Name of the API ECS service"
  type        = string
}

# ALB Resources
variable "alb_arn" {
  description = "ARN of the Application Load Balancer"
  type        = string
}

variable "alb_target_group_api_arn_suffix" {
  description = "ARN suffix of the API target group"
  type        = string
}

# RDS Resources
variable "rds_instance_id" {
  description = "RDS instance identifier"
  type        = string
}

variable "rds_instance_class" {
  description = "RDS instance class (for alarm thresholds)"
  type        = string
}

# ElastiCache Resources
variable "elasticache_replication_group_id" {
  description = "ElastiCache replication group ID"
  type        = string
}

variable "elasticache_cache_cluster_id" {
  description = "ElastiCache cache cluster ID (for CloudWatch metrics)"
  type        = string
  default     = null
}

# SNS Topic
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

# Alarm Configuration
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

