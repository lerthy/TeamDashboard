# ============================================================================
# Observability Module - Outputs
# ============================================================================

output "dashboard_name" {
  description = "Name of the CloudWatch dashboard"
  value       = aws_cloudwatch_dashboard.main.dashboard_name
}

output "dashboard_arn" {
  description = "ARN of the CloudWatch dashboard"
  value       = "arn:aws:cloudwatch:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:dashboard/${aws_cloudwatch_dashboard.main.dashboard_name}"
}

output "ecs_api_cpu_alarm_arn" {
  description = "ARN of the ECS API service CPU alarm"
  value       = var.enable_cpu_alarms ? aws_cloudwatch_metric_alarm.ecs_api_cpu_high[0].arn : null
}

output "ecs_api_memory_alarm_arn" {
  description = "ARN of the ECS API service memory alarm"
  value       = var.enable_memory_alarms ? aws_cloudwatch_metric_alarm.ecs_api_memory_high[0].arn : null
}

output "alb_5xx_errors_alarm_arn" {
  description = "ARN of the ALB 5xx errors alarm"
  value       = var.enable_error_rate_alarms ? aws_cloudwatch_metric_alarm.alb_5xx_errors[0].arn : null
}

output "alb_high_response_time_alarm_arn" {
  description = "ARN of the ALB high response time alarm"
  value       = var.enable_error_rate_alarms ? aws_cloudwatch_metric_alarm.alb_high_response_time[0].arn : null
}

output "rds_cpu_alarm_arn" {
  description = "ARN of the RDS CPU alarm"
  value       = var.enable_rds_alarms ? aws_cloudwatch_metric_alarm.rds_cpu_high[0].arn : null
}

output "rds_connections_alarm_arn" {
  description = "ARN of the RDS connections alarm"
  value       = var.enable_rds_alarms ? aws_cloudwatch_metric_alarm.rds_connections_high[0].arn : null
}

output "rds_free_storage_alarm_arn" {
  description = "ARN of the RDS free storage alarm"
  value       = var.enable_rds_alarms ? aws_cloudwatch_metric_alarm.rds_free_storage_low[0].arn : null
}

output "elasticache_cpu_alarm_arn" {
  description = "ARN of the ElastiCache CPU alarm"
  value       = var.enable_elasticache_alarms ? aws_cloudwatch_metric_alarm.elasticache_cpu_high[0].arn : null
}

output "elasticache_memory_alarm_arn" {
  description = "ARN of the ElastiCache memory alarm"
  value       = var.enable_elasticache_alarms ? aws_cloudwatch_metric_alarm.elasticache_memory_high[0].arn : null
}

output "elasticache_evictions_alarm_arn" {
  description = "ARN of the ElastiCache evictions alarm"
  value       = var.enable_elasticache_alarms ? aws_cloudwatch_metric_alarm.elasticache_evictions_high[0].arn : null
}

output "sns_topic_arn" {
  description = "ARN of the SNS topic for alarm notifications"
  value       = local.sns_topic_arn
}

