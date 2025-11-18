# ============================================================================
# ElastiCache Snapshot Replication - Cost-Optimized Warm-Standby
# ============================================================================
# This file handles cross-region snapshot replication for ElastiCache.
# In primary region: Automated snapshots are created hourly (RPO ≤ 1h)
# In secondary region: S3 bucket for snapshot storage and Lambda for restore
# ============================================================================

# S3 bucket for ElastiCache snapshot storage in secondary region
resource "aws_s3_bucket" "elasticache_snapshots" {
  count  = !var.is_primary_region && var.enable_cross_region_snapshot_replication ? 1 : 0
  bucket = "${var.project_name}-elasticache-snapshots-${var.environment}-${data.aws_region.current.name}"

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-elasticache-snapshots-${var.environment}"
      Purpose     = "ElastiCache snapshot storage for warm-standby"
      Environment = var.environment
    }
  )
}

# S3 bucket versioning for ElastiCache snapshots
resource "aws_s3_bucket_versioning" "elasticache_snapshots" {
  count  = !var.is_primary_region && var.enable_cross_region_snapshot_replication ? 1 : 0
  bucket = aws_s3_bucket.elasticache_snapshots[0].id

  versioning_configuration {
    status = "Enabled"
  }
}

# S3 bucket encryption for ElastiCache snapshots
resource "aws_s3_bucket_server_side_encryption_configuration" "elasticache_snapshots" {
  count  = !var.is_primary_region && var.enable_cross_region_snapshot_replication ? 1 : 0
  bucket = aws_s3_bucket.elasticache_snapshots[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# S3 bucket lifecycle policy for ElastiCache snapshots (retain for 7 days)
resource "aws_s3_bucket_lifecycle_configuration" "elasticache_snapshots" {
  count  = !var.is_primary_region && var.enable_cross_region_snapshot_replication ? 1 : 0
  bucket = aws_s3_bucket.elasticache_snapshots[0].id

  rule {
    id     = "delete-old-snapshots"
    status = "Enabled"

    filter {
      prefix = ""
    }

    expiration {
      days = 7
    }
  }
}

# EventBridge rule to copy snapshots from primary region (triggered by snapshot creation)
# Note: This requires manual setup or a Lambda function to copy snapshots cross-region
# ElastiCache snapshots are region-specific and need to be manually copied or automated via Lambda


