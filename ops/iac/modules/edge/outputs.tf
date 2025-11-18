# ============================================================================
# Edge Module - Outputs
# ============================================================================

# ACM Outputs
output "acm_certificate_arn" {
  description = "ARN of the ACM certificate"
  value       = module.acm.certificate_arn
}

output "acm_certificate_status" {
  description = "Status of the ACM certificate"
  value       = module.acm.certificate_status
}

# WAF Outputs
output "waf_web_acl_arn" {
  description = "ARN of the WAF WebACL"
  value       = module.waf.web_acl_arn
}

output "waf_web_acl_id" {
  description = "ID of the WAF WebACL"
  value       = module.waf.web_acl_id
}

# CloudFront Outputs
output "cloudfront_distribution_id" {
  description = "ID of the CloudFront distribution"
  value       = length(module.cloudfront) > 0 ? module.cloudfront[0].distribution_id : null
}

output "cloudfront_distribution_arn" {
  description = "ARN of the CloudFront distribution"
  value       = length(module.cloudfront) > 0 ? module.cloudfront[0].distribution_arn : null
}

output "cloudfront_distribution_domain_name" {
  description = "Domain name of the CloudFront distribution"
  value       = length(module.cloudfront) > 0 ? module.cloudfront[0].distribution_domain_name : null
}

output "cloudfront_distribution_hosted_zone_id" {
  description = "Hosted zone ID of the CloudFront distribution"
  value       = length(module.cloudfront) > 0 ? module.cloudfront[0].distribution_hosted_zone_id : null
}

# Route53 Outputs
output "route53_hosted_zone_id" {
  description = "Route53 hosted zone ID"
  value       = local.route53_zone_id
}

output "route53_name_servers" {
  description = "Name servers for the Route53 hosted zone"
  value       = module.route53_zone.name_servers
}

output "route53_record_fqdn" {
  description = "FQDN of the Route53 DNS records"
  value       = length(aws_route53_record.cloudfront_a) > 0 ? aws_route53_record.cloudfront_a[0].fqdn : null
}

