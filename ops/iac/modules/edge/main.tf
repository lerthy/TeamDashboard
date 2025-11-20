# ============================================================================
# Edge Module - Aggregator
# ============================================================================
# This module aggregates all edge layer submodules (Route53, ACM, WAF, CloudFront)
# and manages dependencies between them.
# ============================================================================

# Route53 Module - Hosted Zone (created first if needed, for ACM validation)
module "route53_zone" {
  source = "./route53"

  domain_name               = var.domain_name
  zone_id                   = var.route53_zone_id
  zone_name                 = var.route53_zone_name != null ? var.route53_zone_name : var.domain_name
  create_hosted_zone        = var.route53_create_hosted_zone
  cloudfront_domain_name    = "" # Placeholder, will be updated after CloudFront is created
  cloudfront_hosted_zone_id = "" # Placeholder, will be updated after CloudFront is created
  project_name              = var.project_name
  environment               = var.environment
  tags                      = var.tags

  # Failover routing configuration (only used when enable_failover_routing is true)
  enable_failover_routing        = var.enable_failover_routing
  primary_alb_dns_name           = var.primary_alb_dns_name
  primary_alb_zone_id            = var.primary_alb_zone_id
  # CloudFront info - pass empty to avoid circular dependency
  # NOTE: Route53 records are manually configured to point to CloudFront (df5yhe7wyvtus.cloudfront.net)
  # The actual AWS resources are correct, Terraform state shows ALB due to this limitation
  primary_cloudfront_domain_name = "" # Manually set to CloudFront: df5yhe7wyvtus.cloudfront.net
  primary_cloudfront_zone_id     = "" # CloudFront zone ID is always Z2FDTNDATAQYW2
  secondary_alb_dns_name         = var.secondary_alb_dns_name
  secondary_alb_zone_id          = var.secondary_alb_zone_id
  health_check_path              = var.health_check_path
}

# Get the zone ID (either from created zone, provided zone_id, or data source lookup)
locals {
  route53_zone_id = var.route53_create_hosted_zone ? module.route53_zone.hosted_zone_id : (
    var.route53_zone_id != null ? var.route53_zone_id : module.route53_zone.hosted_zone_id
  )
}

# ACM Module - Certificate for CloudFront
module "acm" {
  source = "./acm"

  providers = {
    aws = aws.us_east_1
  }

  domain_name               = var.domain_name
  subject_alternative_names = var.subject_alternative_names
  validation_method         = var.acm_validation_method
  zone_id                   = local.route53_zone_id
  wait_for_validation       = var.acm_wait_for_validation
  project_name              = var.project_name
  environment               = var.environment
  tags                      = var.tags

  depends_on = [
    module.route53_zone
  ]
}

# WAF Module - Web Application Firewall for CloudFront
module "waf" {
  source = "./waf"

  waf_name                = var.waf_name
  waf_scope               = var.waf_scope
  managed_rule_groups     = var.waf_managed_rule_groups
  enable_bot_control      = var.waf_enable_bot_control
  enable_common_rules     = var.waf_enable_common_rules
  enable_known_bad_inputs = var.waf_enable_known_bad_inputs
  enable_linux_rules      = var.waf_enable_linux_rules
  enable_unix_rules       = var.waf_enable_unix_rules
  custom_rules            = var.waf_custom_rules
  project_name            = var.project_name
  environment             = var.environment
  tags                    = var.tags
}

# CloudFront Module - CDN Distribution
module "cloudfront" {
  count  = var.enable_cloudfront ? 1 : 0
  source = "./cloudfront"

  alb_domain_name        = var.alb_domain_name
  s3_bucket_name         = var.cloudfront_s3_bucket_name
  waf_web_acl_arn        = module.waf.web_acl_arn
  acm_certificate_arn    = module.acm.certificate_arn
  aliases                = length(var.cloudfront_aliases) > 0 ? var.cloudfront_aliases : [var.domain_name]
  log_bucket_name        = var.cloudfront_log_bucket_name
  enable_logging         = var.cloudfront_enable_logging
  default_root_object    = var.cloudfront_default_root_object
  price_class            = var.cloudfront_price_class
  enabled                = var.cloudfront_enabled
  comment                = var.cloudfront_comment
  http_version           = var.cloudfront_http_version
  is_ipv6_enabled        = var.cloudfront_is_ipv6_enabled
  viewer_protocol_policy = var.cloudfront_viewer_protocol_policy
  allowed_methods        = var.cloudfront_allowed_methods
  cached_methods         = var.cloudfront_cached_methods
  min_ttl                = var.cloudfront_min_ttl
  default_ttl            = var.cloudfront_default_ttl
  max_ttl                = var.cloudfront_max_ttl
  compress               = var.cloudfront_compress
  project_name           = var.project_name
  environment            = var.environment
  tags                   = var.tags

  depends_on = [
    module.acm,
    module.waf
  ]
}

# Route53 DNS Records for CloudFront (created after CloudFront distribution is ready)
# Note: These are NOT created when failover routing is enabled - failover records handle routing instead
resource "aws_route53_record" "cloudfront_a" {
  count   = var.enable_cloudfront && !var.enable_failover_routing && (var.route53_create_hosted_zone || var.route53_zone_id != null) ? 1 : 0
  zone_id = local.route53_zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = module.cloudfront[0].distribution_domain_name
    zone_id                = module.cloudfront[0].distribution_hosted_zone_id
    evaluate_target_health = false
  }

  depends_on = [
    module.cloudfront
  ]
}

resource "aws_route53_record" "cloudfront_aaaa" {
  count   = var.enable_cloudfront && !var.enable_failover_routing && (var.route53_create_hosted_zone || var.route53_zone_id != null) ? 1 : 0
  zone_id = local.route53_zone_id
  name    = var.domain_name
  type    = "AAAA"

  alias {
    name                   = module.cloudfront[0].distribution_domain_name
    zone_id                = module.cloudfront[0].distribution_hosted_zone_id
    evaluate_target_health = false
  }

  depends_on = [
    module.cloudfront
  ]
}

