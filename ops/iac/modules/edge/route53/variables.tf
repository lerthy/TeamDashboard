# ============================================================================
# Route53 Module - Variables
# ============================================================================

variable "domain_name" {
  description = "Domain name for the hosted zone and DNS records"
  type        = string
}

variable "zone_id" {
  description = "Existing Route53 hosted zone ID (optional - will be looked up using zone_name if not provided and create_hosted_zone is false)"
  type        = string
  default     = null
}

variable "zone_name" {
  description = "Route53 hosted zone name for data source lookup (used when create_hosted_zone is false and zone_id is null)"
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

# Failover routing variables
variable "primary_alb_dns_name" {
  description = "DNS name of the primary region ALB"
  type        = string
  default     = ""
}

variable "primary_alb_zone_id" {
  description = "Hosted zone ID of the primary region ALB"
  type        = string
  default     = ""
}

variable "secondary_alb_dns_name" {
  description = "DNS name of the secondary region ALB"
  type        = string
  default     = ""
}

variable "secondary_alb_zone_id" {
  description = "Hosted zone ID of the secondary region ALB"
  type        = string
  default     = ""
}

variable "primary_cloudfront_domain_name" {
  description = "CloudFront distribution domain name for primary region (for failover routing)"
  type        = string
  default     = ""
}

variable "primary_cloudfront_zone_id" {
  description = "CloudFront distribution hosted zone ID for primary region (for failover routing)"
  type        = string
  default     = ""
}

variable "enable_failover_routing" {
  description = "Enable Route53 failover routing between primary and secondary regions"
  type        = bool
  default     = false
}

variable "health_check_path" {
  description = "Health check path for ALB health checks"
  type        = string
  default     = "/health"
}

variable "health_check_port" {
  description = "Health check port for ALB health checks"
  type        = number
  default     = 443
}

variable "health_check_protocol" {
  description = "Health check protocol (HTTP or HTTPS)"
  type        = string
  default     = "HTTPS"
}

variable "health_check_interval" {
  description = "Health check interval in seconds"
  type        = number
  default     = 30
}

variable "health_check_timeout" {
  description = "Health check timeout in seconds"
  type        = number
  default     = 5
}

variable "health_check_healthy_threshold" {
  description = "Number of consecutive successful health checks required"
  type        = number
  default     = 2
}

variable "health_check_unhealthy_threshold" {
  description = "Number of consecutive failed health checks required"
  type        = number
  default     = 3
}

