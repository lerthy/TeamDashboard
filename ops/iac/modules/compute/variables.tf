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

variable "ecr_image_web" {
  description = "ECR image URI for web service"
  type        = string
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

variable "web_cpu" {
  description = "CPU units for web service (256 = 0.25 vCPU)"
  type        = number
  default     = 256
}

variable "web_memory" {
  description = "Memory in MB for web service"
  type        = number
  default     = 512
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

variable "web_desired_count" {
  description = "Desired number of web service tasks"
  type        = number
  default     = 2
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

variable "web_target_group_arn" {
  description = "ARN of the web target group from ALB module"
  type        = string
  default     = null
}

variable "api_target_group_arn" {
  description = "ARN of the API target group from ALB module"
  type        = string
  default     = null
}

