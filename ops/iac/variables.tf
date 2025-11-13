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

