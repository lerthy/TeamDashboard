# ============================================================================
# Edge Module - Variables
# ============================================================================

variable "domain_name" {
  description = "Primary domain name for the edge layer"
  type        = string
}

variable "alb_domain_name" {
  description = "ALB domain name from compute layer"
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

variable "tags" {
  description = "A map of tags to assign to the resources"
  type        = map(string)
  default     = {}
}

# ACM Variables
variable "subject_alternative_names" {
  description = "List of subject alternative names for ACM certificate"
  type        = list(string)
  default     = []
}

variable "acm_validation_method" {
  description = "ACM certificate validation method"
  type        = string
  default     = "DNS"
}

variable "acm_wait_for_validation" {
  description = "Whether to wait for ACM certificate validation"
  type        = bool
  default     = false
}

variable "route53_zone_id" {
  description = "Route53 hosted zone ID (required if not creating new zone)"
  type        = string
  default     = null
}

variable "route53_create_hosted_zone" {
  description = "Whether to create a new Route53 hosted zone"
  type        = bool
  default     = false
}

# WAF Variables
variable "waf_name" {
  description = "Name for the WAF WebACL"
  type        = string
}

variable "waf_scope" {
  description = "Scope of the WAF WebACL"
  type        = string
  default     = "CLOUDFRONT"
}

variable "waf_managed_rule_groups" {
  description = "List of managed rule group configurations for WAF"
  type = list(object({
    name            = string
    vendor_name     = optional(string, "AWS")
    priority        = optional(number)
    excluded_rules  = optional(list(string), [])
  }))
  default = []
}

variable "waf_enable_bot_control" {
  description = "Enable AWS Managed Rules Bot Control rule set"
  type        = bool
  default     = false
}

variable "waf_enable_common_rules" {
  description = "Enable AWS Managed Rules Common Rule Set"
  type        = bool
  default     = true
}

variable "waf_enable_known_bad_inputs" {
  description = "Enable AWS Managed Rules Known Bad Inputs Rule Set"
  type        = bool
  default     = true
}

variable "waf_enable_linux_rules" {
  description = "Enable AWS Managed Rules Linux Rule Set"
  type        = bool
  default     = true
}

variable "waf_enable_unix_rules" {
  description = "Enable AWS Managed Rules Unix Rule Set"
  type        = bool
  default     = true
}

variable "waf_custom_rules" {
  description = "List of custom rule configurations for WAF"
  type = list(object({
    name            = string
    priority        = number
    statement       = any
    action          = string
    visibility_config = object({
      cloudwatch_metrics_enabled = bool
      metric_name                = string
      sampled_requests_enabled   = bool
    })
  }))
  default = []
}

# CloudFront Variables
variable "cloudfront_log_bucket_name" {
  description = "S3 bucket name for CloudFront access logs. Must reference an existing bucket. Only used if cloudfront_enable_logging is true."
  type        = string
  default     = null
}

variable "cloudfront_enable_logging" {
  description = "Whether to enable CloudFront access logging. If true, cloudfront_log_bucket_name must be set to an existing bucket."
  type        = bool
  default     = false
}

variable "cloudfront_default_root_object" {
  description = "Default root object for CloudFront"
  type        = string
  default     = "index.html"
}

variable "cloudfront_price_class" {
  description = "Price class for CloudFront distribution"
  type        = string
  default     = "PriceClass_100"
}

variable "cloudfront_enabled" {
  description = "Whether the CloudFront distribution is enabled"
  type        = bool
  default     = true
}

variable "cloudfront_comment" {
  description = "Comment for CloudFront distribution"
  type        = string
  default     = null
}

variable "cloudfront_http_version" {
  description = "Maximum HTTP version for CloudFront"
  type        = string
  default     = "http2"
}

variable "cloudfront_is_ipv6_enabled" {
  description = "Whether IPv6 is enabled for CloudFront"
  type        = bool
  default     = true
}

variable "cloudfront_viewer_protocol_policy" {
  description = "Viewer protocol policy for CloudFront"
  type        = string
  default     = "redirect-to-https"
}

variable "cloudfront_allowed_methods" {
  description = "Allowed HTTP methods for CloudFront"
  type        = list(string)
  default     = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
}

variable "cloudfront_cached_methods" {
  description = "Cached HTTP methods for CloudFront"
  type        = list(string)
  default     = ["GET", "HEAD"]
}

variable "cloudfront_min_ttl" {
  description = "Minimum TTL for CloudFront cache"
  type        = number
  default     = 0
}

variable "cloudfront_default_ttl" {
  description = "Default TTL for CloudFront cache"
  type        = number
  default     = 3600
}

variable "cloudfront_max_ttl" {
  description = "Maximum TTL for CloudFront cache"
  type        = number
  default     = 86400
}

variable "cloudfront_compress" {
  description = "Whether to compress content in CloudFront"
  type        = bool
  default     = true
}

