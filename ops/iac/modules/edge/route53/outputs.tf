# ============================================================================
# Route53 Module - Outputs
# ============================================================================

output "hosted_zone_id" {
  description = "Route53 hosted zone ID"
  value       = local.hosted_zone_id
}

output "name_servers" {
  description = "Name servers for the hosted zone (if created)"
  value       = var.create_hosted_zone ? aws_route53_zone.main[0].name_servers : null
}

output "record_fqdn" {
  description = "FQDN of the created DNS records"
  value       = length(aws_route53_record.cloudfront_a) > 0 ? aws_route53_record.cloudfront_a[0].fqdn : null
}

output "zone_name" {
  description = "Name of the hosted zone"
  value       = var.domain_name
}

