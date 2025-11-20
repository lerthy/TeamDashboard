# ============================================================================
# Data Module - Outputs
# ============================================================================

output "rds_endpoint" {
  description = "RDS instance endpoint"
  value       = var.is_primary_region ? aws_db_instance.main[0].endpoint : null
}

output "rds_address" {
  description = "RDS instance address (hostname without port)"
  value       = var.is_primary_region ? aws_db_instance.main[0].address : null
}

output "rds_port" {
  description = "RDS instance port"
  value       = var.is_primary_region ? aws_db_instance.main[0].port : null
}

output "rds_arn" {
  description = "RDS instance ARN"
  value       = var.is_primary_region ? aws_db_instance.main[0].arn : null
}

output "rds_id" {
  description = "RDS instance ID (identifier for CloudWatch metrics)"
  value       = var.is_primary_region ? aws_db_instance.main[0].identifier : null
}

output "rds_security_group_id" {
  description = "RDS security group ID"
  value       = aws_security_group.rds.id
}

output "elasticache_endpoint" {
  description = "ElastiCache primary endpoint (configuration endpoint for cluster mode)"
  value       = var.is_primary_region && length(aws_elasticache_replication_group.main) > 0 ? (aws_elasticache_replication_group.main[0].configuration_endpoint_address != "" ? aws_elasticache_replication_group.main[0].configuration_endpoint_address : aws_elasticache_replication_group.main[0].primary_endpoint_address) : null
}

output "elasticache_primary_endpoint" {
  description = "ElastiCache primary endpoint address"
  value       = var.is_primary_region && length(aws_elasticache_replication_group.main) > 0 ? aws_elasticache_replication_group.main[0].primary_endpoint_address : null
}

output "elasticache_reader_endpoint" {
  description = "ElastiCache reader endpoint address"
  value       = var.is_primary_region && length(aws_elasticache_replication_group.main) > 0 ? aws_elasticache_replication_group.main[0].reader_endpoint_address : null
}

output "elasticache_port" {
  description = "ElastiCache port"
  value       = var.is_primary_region && length(aws_elasticache_replication_group.main) > 0 ? aws_elasticache_replication_group.main[0].port : null
}

output "elasticache_arn" {
  description = "ElastiCache replication group ARN"
  value       = var.is_primary_region && length(aws_elasticache_replication_group.main) > 0 ? aws_elasticache_replication_group.main[0].arn : null
}

output "elasticache_security_group_id" {
  description = "ElastiCache security group ID"
  value       = aws_security_group.elasticache.id
}

output "elasticache_replication_group_id" {
  description = "ElastiCache replication group ID"
  value       = var.is_primary_region && length(aws_elasticache_replication_group.main) > 0 ? aws_elasticache_replication_group.main[0].replication_group_id : null
}

output "elasticache_cache_cluster_id" {
  description = "ElastiCache cache cluster ID (for CloudWatch metrics)"
  # For single-node Redis, the cache cluster ID is typically {replication-group-id}-001
  # We'll use a data source to get the actual cache cluster ID
  value = var.is_primary_region && length(aws_elasticache_replication_group.main) > 0 ? "${aws_elasticache_replication_group.main[0].replication_group_id}-001" : null
}

output "db_username_secret_arn" {
  description = "ARN of the database username secret"
  value       = data.aws_secretsmanager_secret.db_username.arn
}

output "db_password_secret_arn" {
  description = "ARN of the database password secret"
  value       = data.aws_secretsmanager_secret.db_password.arn
}

output "jwt_secret_arn" {
  description = "ARN of the JWT secret"
  value       = length(data.aws_secretsmanager_secret.jwt_secret) > 0 ? data.aws_secretsmanager_secret.jwt_secret[0].arn : null
}

