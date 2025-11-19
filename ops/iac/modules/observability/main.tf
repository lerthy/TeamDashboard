# ============================================================================
# Observability Module - Main Resources
# ============================================================================
# This module creates CloudWatch dashboards, alarms, and metrics for
# monitoring infrastructure health and performance.
# ============================================================================

# Data source for current AWS region
data "aws_region" "current" {}

# Data source for current AWS account
data "aws_caller_identity" "current" {}

# ============================================================================
# SNS Topic for Alarm Notifications
# ============================================================================

# SNS Topic for CloudWatch Alarms
resource "aws_sns_topic" "alarm_notifications" {
  count = var.create_sns_topic ? 1 : 0
  name  = "${var.project_name}-${var.environment}-alarm-notifications"

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-alarm-notifications"
    }
  )
}

# Email subscriptions to SNS topic
resource "aws_sns_topic_subscription" "email_subscriptions" {
  count     = var.create_sns_topic && length(var.sns_notification_emails) > 0 ? length(var.sns_notification_emails) : 0
  topic_arn = aws_sns_topic.alarm_notifications[0].arn
  protocol  = "email"
  endpoint  = var.sns_notification_emails[count.index]
}

# Local value for SNS topic ARN (use created topic or provided one)
locals {
  sns_topic_arn = var.sns_topic_arn != null ? var.sns_topic_arn : (var.create_sns_topic ? aws_sns_topic.alarm_notifications[0].arn : null)
  
  # Extract ALB LoadBalancer dimension suffix (app/name/id) from ARN
  # ALB ARN format: arn:aws:elasticloadbalancing:region:account-id:loadbalancer/app/name/id
  alb_arn_parts = split("/", var.alb_arn)
  alb_suffix    = join("/", slice(local.alb_arn_parts, length(local.alb_arn_parts) - 3, length(local.alb_arn_parts)))
}

# ============================================================================
# CloudWatch Dashboard
# ============================================================================

resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "${var.project_name}-${var.environment}-dashboard"

  dashboard_body = jsonencode({
    widgets = [
      # ECS Cluster Metrics
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/ECS", "CPUUtilization", "ServiceName", var.ecs_service_api_name, "ClusterName", var.ecs_cluster_name, { "stat" = "Average" }],
            [".", "MemoryUtilization", ".", var.ecs_service_api_name, ".", var.ecs_cluster_name, { "stat" = "Average" }]
          ]
          period = 300
          stat   = "Average"
          region = data.aws_region.current.name
          title  = "ECS API Service CPU and Memory Utilization"
        }
      },
      # ALB Metrics
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/ApplicationELB", "RequestCount", "LoadBalancer", local.alb_suffix, { "stat" = "Sum" }],
            [".", "TargetResponseTime", ".", local.alb_suffix, { "stat" = "Average" }],
            [".", "HTTPCode_Target_2XX_Count", ".", local.alb_suffix, { "stat" = "Sum" }],
            [".", "HTTPCode_Target_4XX_Count", ".", local.alb_suffix, { "stat" = "Sum" }],
            [".", "HTTPCode_Target_5XX_Count", ".", local.alb_suffix, { "stat" = "Sum" }]
          ]
          period = 300
          stat   = "Average"
          region = data.aws_region.current.name
          title  = "ALB Request Metrics"
        }
      },
      # RDS Metrics
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", var.rds_instance_id, { "stat" = "Average" }],
            [".", "DatabaseConnections", ".", var.rds_instance_id, { "stat" = "Average" }],
            [".", "ReadLatency", ".", var.rds_instance_id, { "stat" = "Average" }],
            [".", "WriteLatency", ".", var.rds_instance_id, { "stat" = "Average" }],
            [".", "FreeableMemory", ".", var.rds_instance_id, { "stat" = "Average" }],
            [".", "FreeStorageSpace", ".", var.rds_instance_id, { "stat" = "Average" }]
          ]
          period = 300
          stat   = "Average"
          region = data.aws_region.current.name
          title  = "RDS Database Metrics (Connections, Latency, Throttles)"
        }
      },
      # ElastiCache Metrics
      {
        type   = "metric"
        x      = 12
        y      = 6
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/ElastiCache", "CPUUtilization", "CacheClusterId", var.elasticache_cache_cluster_id != null ? var.elasticache_cache_cluster_id : var.elasticache_replication_group_id, { "stat" = "Average" }],
            ["AWS/ElastiCache", "NetworkBytesIn", "CacheClusterId", var.elasticache_cache_cluster_id != null ? var.elasticache_cache_cluster_id : var.elasticache_replication_group_id, { "stat" = "Sum" }],
            ["AWS/ElastiCache", "NetworkBytesOut", "CacheClusterId", var.elasticache_cache_cluster_id != null ? var.elasticache_cache_cluster_id : var.elasticache_replication_group_id, { "stat" = "Sum" }],
            ["AWS/ElastiCache", "Evictions", "CacheClusterId", var.elasticache_cache_cluster_id != null ? var.elasticache_cache_cluster_id : var.elasticache_replication_group_id, { "stat" = "Sum" }]
          ]
          period = 300
          stat   = "Average"
          region = data.aws_region.current.name
          title  = "ElastiCache Redis Metrics"
        }
      },
      # Cache Hit Ratio (calculated metric)
      {
        type   = "metric"
        x      = 0
        y      = 12
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/ElastiCache", "CacheHits", "CacheClusterId", var.elasticache_cache_cluster_id != null ? var.elasticache_cache_cluster_id : var.elasticache_replication_group_id, { "stat" = "Sum", "id" = "m1" }],
            ["AWS/ElastiCache", "CacheMisses", "CacheClusterId", var.elasticache_cache_cluster_id != null ? var.elasticache_cache_cluster_id : var.elasticache_replication_group_id, { "stat" = "Sum", "id" = "m2" }],
            [{ "expression" = "(m1/(m1+m2))*100", "label" = "Cache Hit Ratio (%)", "id" = "e1" }]
          ]
          period = 300
          stat   = "Average"
          region = data.aws_region.current.name
          title  = "ElastiCache Cache Hit Ratio"
          yAxis = {
            left = {
              min = 0
              max = 100
            }
          }
        }
      }
    ]
  })
}

# ============================================================================
# CloudWatch Alarms - ECS
# ============================================================================

# ECS API Service - High CPU
resource "aws_cloudwatch_metric_alarm" "ecs_api_cpu_high" {
  count               = var.enable_cpu_alarms ? 1 : 0
  alarm_name          = "${var.project_name}-${var.environment}-ecs-api-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.alarm_evaluation_periods
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ECS"
  period              = var.alarm_period
  statistic           = var.alarm_statistic
  threshold           = var.cpu_threshold
  alarm_description   = "This metric monitors ECS API service CPU utilization"
  alarm_actions       = local.sns_topic_arn != null ? [local.sns_topic_arn] : []

  dimensions = {
    ClusterName = var.ecs_cluster_name
    ServiceName = var.ecs_service_api_name
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-ecs-api-cpu-high"
    }
  )
}

# ECS API Service - High Memory
resource "aws_cloudwatch_metric_alarm" "ecs_api_memory_high" {
  count               = var.enable_memory_alarms ? 1 : 0
  alarm_name          = "${var.project_name}-${var.environment}-ecs-api-memory-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.alarm_evaluation_periods
  metric_name         = "MemoryUtilization"
  namespace           = "AWS/ECS"
  period              = var.alarm_period
  statistic           = var.alarm_statistic
  threshold           = var.memory_threshold
  alarm_description   = "This metric monitors ECS API service memory utilization"
  alarm_actions       = local.sns_topic_arn != null ? [local.sns_topic_arn] : []

  dimensions = {
    ClusterName = var.ecs_cluster_name
    ServiceName = var.ecs_service_api_name
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-ecs-api-memory-high"
    }
  )
}

# ============================================================================
# CloudWatch Alarms - ALB
# ============================================================================

# ALB - High Error Rate (5xx) - Percentage-based (>5% for 5 minutes)
resource "aws_cloudwatch_metric_alarm" "alb_5xx_errors" {
  count               = var.enable_error_rate_alarms ? 1 : 0
  alarm_name          = "${var.project_name}-${var.environment}-alb-5xx-error-rate"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  threshold           = 5.0
  alarm_description   = "This metric monitors ALB 5xx error rate percentage (>5% for 5 minutes)"
  alarm_actions       = local.sns_topic_arn != null ? [local.sns_topic_arn] : []

  metric_query {
    id          = "e1"
    expression  = "(m1/m2)*100"
    label       = "5xx Error Rate (%)"
    return_data = true
  }

  metric_query {
    id = "m1"
    metric {
      metric_name = "HTTPCode_Target_5XX_Count"
      namespace   = "AWS/ApplicationELB"
      period      = 300
      stat        = "Sum"
      dimensions = {
        LoadBalancer = local.alb_suffix
      }
    }
  }

  metric_query {
    id = "m2"
    metric {
      metric_name = "RequestCount"
      namespace   = "AWS/ApplicationELB"
      period      = 300
      stat        = "Sum"
      dimensions = {
        LoadBalancer = local.alb_suffix
      }
    }
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-alb-5xx-error-rate"
    }
  )
}

# ALB - High Response Time
resource "aws_cloudwatch_metric_alarm" "alb_high_response_time" {
  count               = var.enable_error_rate_alarms ? 1 : 0
  alarm_name          = "${var.project_name}-${var.environment}-alb-high-response-time"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.alarm_evaluation_periods
  metric_name         = "TargetResponseTime"
  namespace           = "AWS/ApplicationELB"
  period              = var.alarm_period
  statistic           = "Average"
  threshold           = 2.0
  alarm_description   = "This metric monitors ALB target response time (seconds)"
  alarm_actions       = local.sns_topic_arn != null ? [local.sns_topic_arn] : []

  dimensions = {
    LoadBalancer = local.alb_suffix
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-alb-high-response-time"
    }
  )
}

# ============================================================================
# CloudWatch Alarms - RDS
# ============================================================================

# RDS - High CPU
resource "aws_cloudwatch_metric_alarm" "rds_cpu_high" {
  count               = var.enable_rds_alarms ? 1 : 0
  alarm_name          = "${var.project_name}-${var.environment}-rds-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.alarm_evaluation_periods
  metric_name         = "CPUUtilization"
  namespace           = "AWS/RDS"
  period              = var.alarm_period
  statistic           = var.alarm_statistic
  threshold           = var.rds_cpu_threshold
  alarm_description   = "This metric monitors RDS CPU utilization"
  alarm_actions       = local.sns_topic_arn != null ? [local.sns_topic_arn] : []

  dimensions = {
    DBInstanceIdentifier = var.rds_instance_id
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-rds-cpu-high"
    }
  )
}

# RDS - High Connection Count
resource "aws_cloudwatch_metric_alarm" "rds_connections_high" {
  count               = var.enable_rds_alarms ? 1 : 0
  alarm_name          = "${var.project_name}-${var.environment}-rds-connections-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.alarm_evaluation_periods
  metric_name         = "DatabaseConnections"
  namespace           = "AWS/RDS"
  period              = var.alarm_period
  statistic           = "Average"
  threshold           = var.rds_connection_threshold
  alarm_description   = "This metric monitors RDS database connection count"
  alarm_actions       = local.sns_topic_arn != null ? [local.sns_topic_arn] : []

  dimensions = {
    DBInstanceIdentifier = var.rds_instance_id
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-rds-connections-high"
    }
  )
}

# RDS - Low Free Storage
resource "aws_cloudwatch_metric_alarm" "rds_free_storage_low" {
  count               = var.enable_rds_alarms ? 1 : 0
  alarm_name          = "${var.project_name}-${var.environment}-rds-free-storage-low"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = var.alarm_evaluation_periods
  metric_name         = "FreeStorageSpace"
  namespace           = "AWS/RDS"
  period              = var.alarm_period
  statistic           = "Average"
  threshold           = 2000000000
  alarm_description   = "This metric monitors RDS free storage space (2GB threshold)"
  alarm_actions       = local.sns_topic_arn != null ? [local.sns_topic_arn] : []

  dimensions = {
    DBInstanceIdentifier = var.rds_instance_id
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-rds-free-storage-low"
    }
  )
}

# ============================================================================
# CloudWatch Alarms - ElastiCache
# ============================================================================

# ElastiCache - High CPU
resource "aws_cloudwatch_metric_alarm" "elasticache_cpu_high" {
  count               = var.enable_elasticache_alarms ? 1 : 0
  alarm_name          = "${var.project_name}-${var.environment}-elasticache-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.alarm_evaluation_periods
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ElastiCache"
  period              = var.alarm_period
  statistic           = var.alarm_statistic
  threshold           = var.elasticache_cpu_threshold
  alarm_description   = "This metric monitors ElastiCache CPU utilization"
  alarm_actions       = local.sns_topic_arn != null ? [local.sns_topic_arn] : []

  dimensions = {
    ReplicationGroupId = var.elasticache_replication_group_id
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-elasticache-cpu-high"
    }
  )
}

# ElastiCache - High Memory Utilization
resource "aws_cloudwatch_metric_alarm" "elasticache_memory_high" {
  count               = var.enable_elasticache_alarms ? 1 : 0
  alarm_name          = "${var.project_name}-${var.environment}-elasticache-memory-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.alarm_evaluation_periods
  metric_name         = "DatabaseMemoryUsagePercentage"
  namespace           = "AWS/ElastiCache"
  period              = var.alarm_period
  statistic           = var.alarm_statistic
  threshold           = var.elasticache_memory_threshold
  alarm_description   = "This metric monitors ElastiCache memory utilization percentage"
  alarm_actions       = local.sns_topic_arn != null ? [local.sns_topic_arn] : []

  dimensions = {
    ReplicationGroupId = var.elasticache_replication_group_id
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-elasticache-memory-high"
    }
  )
}

# ElastiCache - High Evictions
resource "aws_cloudwatch_metric_alarm" "elasticache_evictions_high" {
  count               = var.enable_elasticache_alarms ? 1 : 0
  alarm_name          = "${var.project_name}-${var.environment}-elasticache-evictions-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.alarm_evaluation_periods
  metric_name         = "Evictions"
  namespace           = "AWS/ElastiCache"
  period              = var.alarm_period
  statistic           = "Sum"
  threshold           = 100
  alarm_description   = "This metric monitors ElastiCache evictions (indicates memory pressure)"
  alarm_actions       = local.sns_topic_arn != null ? [local.sns_topic_arn] : []

  dimensions = {
    ReplicationGroupId = var.elasticache_replication_group_id
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-elasticache-evictions-high"
    }
  )
}

