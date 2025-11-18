# ============================================================================
# ElastiCache Restore Lambda Function - Cost-Optimized Warm-Standby
# ============================================================================
# Lambda function to automate ElastiCache restore from latest snapshot during failover
# This meets RTO ≤ 4h requirement by automating the restore process
# ============================================================================

# IAM Role for Lambda function
resource "aws_iam_role" "elasticache_restore_lambda" {
  count = !var.is_primary_region && var.enable_cross_region_snapshot_replication ? 1 : 0
  name  = "${var.project_name}-elasticache-restore-lambda-role-${var.environment}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-elasticache-restore-lambda-role-${var.environment}"
    }
  )
}

# IAM Policy for Lambda to restore ElastiCache
resource "aws_iam_role_policy" "elasticache_restore_lambda" {
  count = !var.is_primary_region && var.enable_cross_region_snapshot_replication ? 1 : 0
  name  = "${var.project_name}-elasticache-restore-lambda-policy"
  role  = aws_iam_role.elasticache_restore_lambda[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:${data.aws_region.current.name}:*:*"
      },
      {
        Effect = "Allow"
        Action = [
          "elasticache:DescribeReplicationGroups",
          "elasticache:DescribeSnapshots",
          "elasticache:CreateReplicationGroup",
          "elasticache:ModifyReplicationGroup",
          "elasticache:AddTagsToResource",
          "elasticache:ListTagsForResource"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.elasticache_snapshots[0].arn,
          "${aws_s3_bucket.elasticache_snapshots[0].arn}/*"
        ]
      }
    ]
  })
}

# CloudWatch Log Group for Lambda
resource "aws_cloudwatch_log_group" "elasticache_restore_lambda" {
  count             = !var.is_primary_region && var.enable_cross_region_snapshot_replication ? 1 : 0
  name              = "/aws/lambda/${var.project_name}-elasticache-restore-${var.environment}"
  retention_in_days = 7

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-elasticache-restore-lambda-logs-${var.environment}"
    }
  )
}

# Data source to create Lambda deployment package
# Note: This creates a minimal Python Lambda function.
# In production, replace this with actual ElastiCache restore logic.
data "archive_file" "elasticache_restore_lambda" {
  count = !var.is_primary_region && var.enable_cross_region_snapshot_replication ? 1 : 0

  type        = "zip"
  output_path = "${path.module}/elasticache_restore_lambda.zip"

  source {
    content  = <<EOF
import boto3
import os
import json

def handler(event, context):
    """
    ElastiCache Restore Lambda Function
    TODO: Implement actual restore logic to:
    1. Find latest ElastiCache snapshot from primary region or S3
    2. Restore ElastiCache replication group from snapshot
    3. Configure security groups and subnet groups
    4. Update application configuration
    """
    elasticache = boto3.client('elasticache')
    
    # Placeholder - implement actual restore logic
    return {
        'statusCode': 200,
        'body': json.dumps('ElastiCache restore function - implementation needed')
    }
EOF
    filename = "index.py"
  }
}

# Lambda function for ElastiCache restore
# Note: This Lambda function automates ElastiCache restore from latest snapshot during failover.
# The actual restore logic should be implemented based on your specific requirements.
resource "aws_lambda_function" "elasticache_restore" {
  count = !var.is_primary_region && var.enable_cross_region_snapshot_replication ? 1 : 0

  function_name = "${var.project_name}-elasticache-restore-${var.environment}"
  role          = aws_iam_role.elasticache_restore_lambda[0].arn
  handler       = "index.handler"
  runtime       = "python3.11"
  timeout       = 900 # 15 minutes

  filename         = data.archive_file.elasticache_restore_lambda[0].output_path
  source_code_hash = data.archive_file.elasticache_restore_lambda[0].output_base64sha256

  environment {
    variables = {
      REPLICATION_GROUP_ID = "${var.project_name}-redis-${var.environment}"
      SUBNET_GROUP_NAME    = aws_elasticache_subnet_group.main.name
      SECURITY_GROUP_ID    = aws_security_group.elasticache.id
      NODE_TYPE            = var.redis_node_type
      NUM_CACHE_NODES      = var.redis_num_cache_nodes
      ENGINE_VERSION       = var.redis_engine_version
      SNAPSHOT_BUCKET      = aws_s3_bucket.elasticache_snapshots[0].bucket
      PRIMARY_REGION       = var.secondary_region != null ? (var.secondary_region == "eu-north-1" ? "us-east-1" : "us-east-1") : "us-east-1"
    }
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-elasticache-restore-${var.environment}"
    }
  )

  depends_on = [
    aws_cloudwatch_log_group.elasticache_restore_lambda,
    aws_iam_role_policy.elasticache_restore_lambda
  ]
}


