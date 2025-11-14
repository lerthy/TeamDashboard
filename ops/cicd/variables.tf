variable "codestar_connection_arn" {
  description = "ARN of the CodeStar connection for GitHub"
  type        = string
}

variable "github_repo_url" {
  description = "GitHub repository URL"
  type        = string
}

variable "github_repo_owner" {
  description = "GitHub repository owner (e.g., 'lerdisalihi-polymaths')"
  type        = string
}

variable "github_repo_name" {
  description = "GitHub repository name (e.g., 'TeamProjectDashboard')"
  type        = string
}

variable "github_branch" {
  description = "GitHub branch to trigger pipelines"
  type        = string
}

variable "aws_region" {
  description = "AWS region for resources"
  type        = string
}

variable "ecr_repository_api" {
  description = "ECR repository name for API"
  type        = string
}

variable "ecr_repository_web" {
  description = "ECR repository name for Web"
  type        = string
}

variable "ecs_cluster_staging" {
  description = "ECS cluster name for staging"
  type        = string
}

variable "ecs_cluster_production" {
  description = "ECS cluster name for production"
  type        = string
}

variable "ecs_service_staging" {
  description = "ECS service name for staging"
  type        = string
}

variable "ecs_service_production" {
  description = "ECS service name for production"
  type        = string
}

variable "s3_bucket_frontend_staging" {
  description = "S3 bucket name for frontend staging"
  type        = string
}

variable "s3_bucket_frontend_production" {
  description = "S3 bucket name for frontend production"
  type        = string
}

variable "cloudfront_distribution_id_staging" {
  description = "CloudFront distribution ID for staging"
  type        = string
  default     = ""
}

variable "cloudfront_distribution_id_production" {
  description = "CloudFront distribution ID for production"
  type        = string
  default     = ""
}

variable "alb_endpoint_staging" {
  description = "ALB endpoint URL for staging health checks"
  type        = string
  default     = ""
}

variable "alb_endpoint_production" {
  description = "ALB endpoint URL for production health checks"
  type        = string
  default     = ""
}

variable "terraform_state_bucket" {
  description = "S3 bucket for Terraform state"
  type        = string
}

variable "terraform_state_lock_table" {
  description = "DynamoDB table for Terraform state locking"
  type        = string
}

variable "sns_notification_emails" {
  description = "List of email addresses for SNS notifications"
  type        = list(string)
  default     = []
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "terraform_working_directory" {
  description = "Working directory for Terraform commands in the repository"
  type        = string
}

variable "terraform_backend_bucket" {
  description = "S3 bucket name for Terraform backend state"
  type        = string
}

variable "terraform_backend_region" {
  description = "AWS region for Terraform backend state"
  type        = string
}

variable "terraform_backend_dynamodb_table" {
  description = "DynamoDB table name for Terraform state locking"
  type        = string
}

variable "project_tag_name" {
  description = "Project name for default tags (e.g., 'TeamProjectDashboard')"
  type        = string
}

