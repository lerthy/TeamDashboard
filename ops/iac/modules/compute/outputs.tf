# ============================================================================
# Compute Module - Outputs
# ============================================================================

output "cluster_name" {
  description = "Name of the ECS cluster"
  value       = aws_ecs_cluster.main.name
}

output "cluster_arn" {
  description = "ARN of the ECS cluster"
  value       = aws_ecs_cluster.main.arn
}

output "web_service_arn" {
  description = "ARN of the web ECS service"
  value       = aws_ecs_service.web.id
}

output "web_service_name" {
  description = "Name of the web ECS service"
  value       = aws_ecs_service.web.name
}

output "api_service_arn" {
  description = "ARN of the API ECS service"
  value       = aws_ecs_service.api.id
}

output "api_service_name" {
  description = "Name of the API ECS service"
  value       = aws_ecs_service.api.name
}

output "web_task_definition_arn" {
  description = "ARN of the web task definition"
  value       = aws_ecs_task_definition.web.arn
}

output "api_task_definition_arn" {
  description = "ARN of the API task definition"
  value       = aws_ecs_task_definition.api.arn
}

# Target groups are now in ALB module
# These outputs are kept for backward compatibility but return null
output "web_target_group_arn" {
  description = "ARN of the web target group (deprecated - use ALB module output)"
  value       = var.web_target_group_arn
}

output "api_target_group_arn" {
  description = "ARN of the API target group (deprecated - use ALB module output)"
  value       = var.api_target_group_arn
}

output "ecs_security_group_id" {
  description = "ID of the ECS security group (for ALB integration)"
  value       = aws_security_group.ecs.id
}

output "ecs_task_execution_role_arn" {
  description = "ARN of the ECS task execution role"
  value       = aws_iam_role.ecs_task_execution.arn
}

