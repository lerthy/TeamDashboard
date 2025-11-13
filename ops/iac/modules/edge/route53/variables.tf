# ============================================================================
# Route53 Module - Variables
# ============================================================================

variable "domain_name" {
  description = "Domain name for the hosted zone and DNS records"
  type        = string
}

variable "zone_id" {
  description = "Existing Route53 hosted zone ID (required if create_hosted_zone is false)"
  type        = string
  default     = null
}

variable "create_hosted_zone" {
  description = "Whether to create a new Route53 hosted zone"
  type        = bool
  default     = false
}

variable "cloudfront_domain_name" {
  description = "CloudFront distribution domain name (from CloudFront module output). Leave empty to skip record creation."
  type        = string
  default     = ""
}

variable "cloudfront_hosted_zone_id" {
  description = "CloudFront distribution hosted zone ID (from CloudFront module output). Leave empty to skip record creation."
  type        = string
  default     = ""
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

variable "tags" {
  description = "A map of tags to assign to the resources"
  type        = map(string)
  default     = {}
}

