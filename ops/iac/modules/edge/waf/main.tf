# ============================================================================
# WAF Module - Main Resources
# ============================================================================
# This module creates a WAFv2 WebACL with AWS managed rule sets and
# optional custom rules for protecting CloudFront distributions.
# ============================================================================

locals {
  # Build managed rule groups list
  default_managed_rules = concat(
    var.enable_common_rules ? [{
      name            = "AWSManagedRulesCommonRuleSet"
      vendor_name     = "AWS"
      priority        = 1
      excluded_rules  = []
    }] : [],
    var.enable_known_bad_inputs ? [{
      name            = "AWSManagedRulesKnownBadInputsRuleSet"
      vendor_name     = "AWS"
      priority        = 2
      excluded_rules  = []
    }] : [],
    var.enable_linux_rules ? [{
      name            = "AWSManagedRulesLinuxRuleSet"
      vendor_name     = "AWS"
      priority        = 3
      excluded_rules  = []
    }] : [],
    var.enable_unix_rules ? [{
      name            = "AWSManagedRulesUnixRuleSet"
      vendor_name     = "AWS"
      priority        = 4
      excluded_rules  = []
    }] : [],
    var.enable_bot_control ? [{
      name            = "AWSManagedRulesBotControlRuleSet"
      vendor_name     = "AWS"
      priority        = 5
      excluded_rules  = []
    }] : []
  )

  # Merge default and custom managed rule groups
  all_managed_rules = concat(local.default_managed_rules, var.managed_rule_groups)

  # Calculate priorities for managed rules if not provided
  managed_rules_with_priority = [
    for idx, rule in local.all_managed_rules : merge(rule, {
      priority = rule.priority != null ? rule.priority : (idx + 1) * 10
    })
  ]

  # Build rules list from managed rules and custom rules
  all_rules = concat(
    [
      for rule in local.managed_rules_with_priority : {
        name     = rule.name
        priority = rule.priority
        override_action = {
          none = {}
          count = null
        }
        action = null  # Managed rules use override_action, not action
        statement = {
          managed_rule_group_statement = {
            name        = rule.name
            vendor_name = rule.vendor_name
            excluded_rule = length(rule.excluded_rules) > 0 ? [
              for excluded in rule.excluded_rules : {
                name = excluded
              }
            ] : []
          }
          # Set other statement types to null for managed rules
          rate_based_statement       = null
          geo_match_statement        = null
          ip_set_reference_statement = null
        }
        visibility_config = {
          cloudwatch_metrics_enabled = true
          metric_name                = "${var.waf_name}-${replace(rule.name, "-", "")}"
          sampled_requests_enabled   = true
        }
      }
    ],
    var.custom_rules
  )
}

# WAFv2 WebACL
resource "aws_wafv2_web_acl" "main" {
  name        = var.waf_name
  description = "WAF WebACL for ${var.project_name} ${var.environment}"
  scope       = var.waf_scope

  default_action {
    allow {}
  }

  dynamic "rule" {
    for_each = local.all_rules
    content {
      name     = rule.value.name
      priority = rule.value.priority

      statement {
        dynamic "managed_rule_group_statement" {
          for_each = rule.value.statement.managed_rule_group_statement != null ? [rule.value.statement.managed_rule_group_statement] : []
          content {
            name        = managed_rule_group_statement.value.name
            vendor_name = managed_rule_group_statement.value.vendor_name
          }
        }

        dynamic "rate_based_statement" {
          for_each = rule.value.statement.rate_based_statement != null ? [rule.value.statement.rate_based_statement] : []
          content {
            limit              = rate_based_statement.value.limit
            aggregate_key_type = rate_based_statement.value.aggregate_key_type
          }
        }

        dynamic "geo_match_statement" {
          for_each = rule.value.statement.geo_match_statement != null ? [rule.value.statement.geo_match_statement] : []
          content {
            country_codes = geo_match_statement.value.country_codes
          }
        }

        dynamic "ip_set_reference_statement" {
          for_each = rule.value.statement.ip_set_reference_statement != null ? [rule.value.statement.ip_set_reference_statement] : []
          content {
            arn = ip_set_reference_statement.value.arn
          }
        }
      }

      override_action {
        dynamic "none" {
          for_each = rule.value.override_action != null && rule.value.override_action.none != null ? [rule.value.override_action.none] : []
          content {}
        }
        dynamic "count" {
          for_each = rule.value.override_action != null && rule.value.override_action.count != null ? [rule.value.override_action.count] : []
          content {}
        }
      }

      # Action is only used for custom rules, not managed rules
      dynamic "action" {
        for_each = rule.value.action != null ? [1] : []
        content {
          dynamic "allow" {
            for_each = rule.value.action == "allow" ? [1] : []
            content {}
          }
          dynamic "block" {
            for_each = rule.value.action == "block" ? [1] : []
            content {}
          }
          dynamic "count" {
            for_each = rule.value.action == "count" ? [1] : []
            content {}
          }
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = rule.value.visibility_config.cloudwatch_metrics_enabled
        metric_name                = rule.value.visibility_config.metric_name
        sampled_requests_enabled   = rule.value.visibility_config.sampled_requests_enabled
      }
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "${var.waf_name}-WebACL"
    sampled_requests_enabled   = true
  }

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-${var.environment}-waf"
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  )
}

