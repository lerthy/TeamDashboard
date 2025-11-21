# ============================================================================
# Route53 Module - Main Resources
# ============================================================================
# This module creates Route53 hosted zone (optional) and DNS records
# pointing to CloudFront distribution.
# ============================================================================

# Route53 Hosted Zone (optional)
resource "aws_route53_zone" "main" {
  count = var.create_hosted_zone ? 1 : 0

  name          = var.domain_name
  force_destroy = false  # Prevent deletion if zone contains records

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-${var.environment}-zone"
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  )

  # Prevent accidental deletion of hosted zone - keep it safe
  lifecycle {
    prevent_destroy = true  # Never destroy the hosted zone to avoid DNS disruption
  }
}

# Data source for existing hosted zone lookup
data "aws_route53_zone" "existing" {
  count = !var.create_hosted_zone && var.zone_id == null && var.zone_name != null ? 1 : 0
  name  = var.zone_name
}

# Get the hosted zone ID (either from created zone, provided zone_id, or data source lookup)
locals {
  hosted_zone_id = var.create_hosted_zone ? aws_route53_zone.main[0].zone_id : (
    var.zone_id != null ? var.zone_id : (
      var.zone_name != null ? data.aws_route53_zone.existing[0].zone_id : null
    )
  )
}

# Route53 A record (alias to CloudFront) - only created if CloudFront domain is provided
resource "aws_route53_record" "cloudfront_a" {
  count   = var.cloudfront_domain_name != "" && var.cloudfront_hosted_zone_id != "" ? 1 : 0
  zone_id = local.hosted_zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = var.cloudfront_domain_name
    zone_id                = var.cloudfront_hosted_zone_id
    evaluate_target_health = false
  }
}

# Route53 AAAA record (alias to CloudFront) - only created if CloudFront domain is provided
resource "aws_route53_record" "cloudfront_aaaa" {
  count   = var.cloudfront_domain_name != "" && var.cloudfront_hosted_zone_id != "" ? 1 : 0
  zone_id = local.hosted_zone_id
  name    = var.domain_name
  type    = "AAAA"

  alias {
    name                   = var.cloudfront_domain_name
    zone_id                = var.cloudfront_hosted_zone_id
    evaluate_target_health = false
  }
}

