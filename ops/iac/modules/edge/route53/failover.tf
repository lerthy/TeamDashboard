# ============================================================================
# Route53 Failover Routing - Multi-Region Warm-Standby
# ============================================================================
# This file creates health checks and failover routing records for multi-region
# warm-standby architecture with primary and secondary regions
# ============================================================================

# Health check for primary region ALB
resource "aws_route53_health_check" "primary_alb" {
  count = var.enable_failover_routing && var.primary_alb_dns_name != "" ? 1 : 0

  fqdn              = var.primary_alb_dns_name
  port              = var.health_check_port
  type              = var.health_check_protocol == "HTTPS" ? "HTTPS" : "HTTP"
  resource_path     = var.health_check_path
  request_interval  = var.health_check_interval
  failure_threshold = var.health_check_unhealthy_threshold

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-${var.environment}-primary-alb-health-check"
      Region      = "primary"
      Environment = var.environment
    }
  )
}

# Health check for secondary region ALB
resource "aws_route53_health_check" "secondary_alb" {
  count = var.enable_failover_routing && var.secondary_alb_dns_name != "" ? 1 : 0

  fqdn              = var.secondary_alb_dns_name
  port              = var.health_check_port
  type              = var.health_check_protocol == "HTTPS" ? "HTTPS" : "HTTP"
  resource_path     = var.health_check_path
  request_interval  = var.health_check_interval
  failure_threshold = var.health_check_unhealthy_threshold

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-${var.environment}-secondary-alb-health-check"
      Region      = "secondary"
      Environment = var.environment
    }
  )
}

# Use the hosted zone ID from main.tf locals

# Primary failover record (PRIMARY type) - points to primary region CloudFront/ALB
resource "aws_route53_record" "primary_failover" {
  count          = var.enable_failover_routing && local.hosted_zone_id != null && var.primary_alb_dns_name != "" ? 1 : 0
  zone_id        = local.hosted_zone_id
  name           = var.domain_name
  type           = "A"
  set_identifier = "primary-region"

  alias {
    name                   = var.primary_alb_dns_name
    zone_id                = var.primary_alb_zone_id
    evaluate_target_health = true
  }

  failover_routing_policy {
    type = "PRIMARY"
  }

  health_check_id = length(aws_route53_health_check.primary_alb) > 0 ? aws_route53_health_check.primary_alb[0].id : null
}

# Secondary failover record (SECONDARY type) - points to secondary region CloudFront/ALB
resource "aws_route53_record" "secondary_failover" {
  count          = var.enable_failover_routing && local.hosted_zone_id != null && var.secondary_alb_dns_name != "" ? 1 : 0
  zone_id        = local.hosted_zone_id
  name           = var.domain_name
  type           = "A"
  set_identifier = "secondary-region"

  alias {
    name                   = var.secondary_alb_dns_name
    zone_id                = var.secondary_alb_zone_id
    evaluate_target_health = true
  }

  failover_routing_policy {
    type = "SECONDARY"
  }

  health_check_id = length(aws_route53_health_check.secondary_alb) > 0 ? aws_route53_health_check.secondary_alb[0].id : null
}

# AAAA records for IPv6 support
resource "aws_route53_record" "primary_failover_aaaa" {
  count          = var.enable_failover_routing && local.hosted_zone_id != null && var.primary_alb_dns_name != "" ? 1 : 0
  zone_id        = local.hosted_zone_id
  name           = var.domain_name
  type           = "AAAA"
  set_identifier = "primary-region-ipv6"

  alias {
    name                   = var.primary_alb_dns_name
    zone_id                = var.primary_alb_zone_id
    evaluate_target_health = true
  }

  failover_routing_policy {
    type = "PRIMARY"
  }

  health_check_id = length(aws_route53_health_check.primary_alb) > 0 ? aws_route53_health_check.primary_alb[0].id : null
}

resource "aws_route53_record" "secondary_failover_aaaa" {
  count          = var.enable_failover_routing && local.hosted_zone_id != null && var.secondary_alb_dns_name != "" ? 1 : 0
  zone_id        = local.hosted_zone_id
  name           = var.domain_name
  type           = "AAAA"
  set_identifier = "secondary-region-ipv6"

  alias {
    name                   = var.secondary_alb_dns_name
    zone_id                = var.secondary_alb_zone_id
    evaluate_target_health = true
  }

  failover_routing_policy {
    type = "SECONDARY"
  }

  health_check_id = length(aws_route53_health_check.secondary_alb) > 0 ? aws_route53_health_check.secondary_alb[0].id : null
}

