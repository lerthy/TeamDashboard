# ============================================================================
# ECR Replication Configuration - Multi-Region Warm-Standby
# ============================================================================
# This file configures ECR replication from primary region to secondary region
# to ensure container images are available in both regions for failover
# ============================================================================

# ECR Replication Configuration
# Note: This is a single resource that configures replication for all repositories
# It should be created in the primary region only
resource "aws_ecr_replication_configuration" "main" {
  count = var.enable_replication && length(var.replication_regions) > 0 ? 1 : 0

  replication_configuration {
    rule {
      destination {
        region      = var.replication_regions[0]
        registry_id = data.aws_caller_identity.current.account_id
      }

      dynamic "destination" {
        for_each = slice(var.replication_regions, 1, length(var.replication_regions))
        content {
          region      = destination.value
          registry_id = data.aws_caller_identity.current.account_id
        }
      }
    }
  }
}


