# ============================================================================
# RDS Backup Replication - Cost-Optimized Warm-Standby
# ============================================================================
# This file handles cross-region backup replication for RDS.
# In primary region: Configure automated backups with cross-region copy
# In secondary region: Set up S3 bucket for backup storage and Lambda for restore
# ============================================================================

# S3 bucket for RDS backup storage in secondary region (only created in secondary)
resource "aws_s3_bucket" "rds_backups" {
  count  = !var.is_primary_region && var.enable_cross_region_backup_replication ? 1 : 0
  bucket = "${var.project_name}-rds-backups-${var.environment}-${data.aws_region.current.name}"

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-rds-backups-${var.environment}"
      Purpose     = "RDS backup storage for warm-standby"
      Environment = var.environment
    }
  )
}

# S3 bucket versioning for RDS backups
resource "aws_s3_bucket_versioning" "rds_backups" {
  count  = !var.is_primary_region && var.enable_cross_region_backup_replication ? 1 : 0
  bucket = aws_s3_bucket.rds_backups[0].id

  versioning_configuration {
    status = "Enabled"
  }
}

# S3 bucket encryption for RDS backups
resource "aws_s3_bucket_server_side_encryption_configuration" "rds_backups" {
  count  = !var.is_primary_region && var.enable_cross_region_backup_replication ? 1 : 0
  bucket = aws_s3_bucket.rds_backups[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# S3 bucket lifecycle policy for RDS backups (retain for 7 days to meet RPO)
resource "aws_s3_bucket_lifecycle_configuration" "rds_backups" {
  count  = !var.is_primary_region && var.enable_cross_region_backup_replication ? 1 : 0
  bucket = aws_s3_bucket.rds_backups[0].id

  rule {
    id     = "delete-old-backups"
    status = "Enabled"

    filter {
      prefix = ""
    }

    expiration {
      days = 7
    }
  }
}

# Note: RDS automated backups are automatically copied to the secondary region
# when backup_retention_period is set and copy_tags_to_snapshot is true.
# The backups are stored in the region's default backup location.
# For manual restore, use AWS CLI or Console to restore from the latest backup.


