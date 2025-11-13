# ============================================================================
# WAF Module - Variables
# ============================================================================

variable "waf_name" {
  description = "Name for the WAF WebACL"
  type        = string
}

variable "waf_scope" {
  description = "Scope of the WAF WebACL (CLOUDFRONT or REGIONAL)"
  type        = string
  default     = "CLOUDFRONT"
  validation {
    condition     = contains(["CLOUDFRONT", "REGIONAL"], var.waf_scope)
    error_message = "waf_scope must be either 'CLOUDFRONT' or 'REGIONAL'."
  }
}

variable "managed_rule_groups" {
  description = "List of managed rule group configurations. Each item should be a map with 'name' and optional 'vendor_name' and 'priority'"
  type = list(object({
    name            = string
    vendor_name     = optional(string, "AWS")
    priority        = optional(number)
    excluded_rules  = optional(list(string), [])
  }))
  default = []
}

variable "enable_bot_control" {
  description = "Enable AWS Managed Rules Bot Control rule set"
  type        = bool
  default     = false
}

variable "enable_common_rules" {
  description = "Enable AWS Managed Rules Common Rule Set (SQL injection, XSS, etc.)"
  type        = bool
  default     = true
}

variable "enable_known_bad_inputs" {
  description = "Enable AWS Managed Rules Known Bad Inputs Rule Set"
  type        = bool
  default     = true
}

variable "enable_linux_rules" {
  description = "Enable AWS Managed Rules Linux Rule Set"
  type        = bool
  default     = true
}

variable "enable_unix_rules" {
  description = "Enable AWS Managed Rules Unix Rule Set"
  type        = bool
  default     = true
}

variable "custom_rules" {
  description = "List of custom rule configurations"
  type = list(object({
    name            = string
    priority        = number
    statement       = any
    action          = string
    visibility_config = object({
      cloudwatch_metrics_enabled = bool
      metric_name                = string
      sampled_requests_enabled    = bool
    })
  }))
  default = []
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

