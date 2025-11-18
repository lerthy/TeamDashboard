# ============================================================================
# ECR Module - Variables
# ============================================================================

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment name (e.g., staging, production)"
  type        = string
}

variable "image_retention_count" {
  description = "Number of latest images to retain in each repository"
  type        = number
}

variable "tags" {
  description = "A map of tags to assign to the resources"
  type        = map(string)
  default     = {}
}

variable "kms_key_arn" {
  description = "KMS key ARN for ECR repository encryption. If not provided, AES256 encryption will be used"
  type        = string
  default     = null
}

variable "ecs_task_execution_role_arn" {
  description = "ARN of the ECS task execution role for repository policy"
  type        = string
  default     = null
}

variable "codebuild_role_arn" {
  description = "ARN of the CodeBuild role for repository policy"
  type        = string
  default     = null
}

variable "enable_image_scanning" {
  description = "Enable image scanning on push for vulnerability checks"
  type        = bool
  default     = true
}

variable "untagged_image_expiration_days" {
  description = "Number of days before untagged images expire"
  type        = number
  default     = 7
}

variable "enable_replication" {
  description = "Enable ECR replication to secondary region"
  type        = bool
  default     = true
}

variable "replication_regions" {
  description = "List of regions to replicate ECR images to"
  type        = list(string)
  default     = []
}

