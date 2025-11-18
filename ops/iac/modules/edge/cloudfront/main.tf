# ============================================================================
# CloudFront Module - Main Resources
# ============================================================================
# This module creates a CloudFront distribution with ALB as origin,
# WAF integration, ACM certificate, and optional access logging.
# ============================================================================

# Data source for existing S3 bucket (only used if logging is enabled)
data "aws_s3_bucket" "existing_logs" {
  count  = var.enable_logging && var.log_bucket_name != null && var.log_bucket_name != "" ? 1 : 0
  bucket = var.log_bucket_name
}

# Local to determine which bucket to use
locals {
  log_bucket_id = var.enable_logging && var.log_bucket_name != null && var.log_bucket_name != "" ? data.aws_s3_bucket.existing_logs[0].id : null
  log_bucket_arn = var.enable_logging && var.log_bucket_name != null && var.log_bucket_name != "" ? data.aws_s3_bucket.existing_logs[0].arn : null
}

# S3 Bucket Policy for CloudFront Logging
# This allows CloudFront to write access logs to the bucket
resource "aws_s3_bucket_policy" "cloudfront_logs" {
  count  = var.enable_logging && var.log_bucket_name != null && var.log_bucket_name != "" ? 1 : 0
  bucket = local.log_bucket_id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowCloudFrontServicePrincipal"
        Effect = "Allow"
        Principal = {
          Service = "cloudfront.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${local.log_bucket_arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.main.arn
          }
        }
      },
      {
        Sid    = "AllowCloudFrontServicePrincipalListBucket"
        Effect = "Allow"
        Principal = {
          Service = "cloudfront.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = local.log_bucket_arn
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.main.arn
          }
        }
      }
    ]
  })
}

# CloudFront Distribution
resource "aws_cloudfront_distribution" "main" {
  enabled             = var.enabled
  is_ipv6_enabled     = var.is_ipv6_enabled
  comment             = var.comment != null ? var.comment : "CloudFront distribution for ${var.project_name} ${var.environment}"
  default_root_object = var.default_root_object
  http_version        = var.http_version
  price_class         = var.price_class

  # Custom domain aliases
  aliases = var.aliases

  # WAF WebACL association
  web_acl_id = var.waf_web_acl_arn

  # Custom origin (ALB)
  origin {
    domain_name = var.alb_domain_name
    origin_id   = "${var.project_name}-alb-origin"

    custom_origin_config {
      http_port                = 80
      https_port               = 443
      origin_protocol_policy   = "https-only"
      origin_ssl_protocols     = ["TLSv1.2"]
      origin_read_timeout      = 60
      origin_keepalive_timeout = 5
    }
  }

  # Default cache behavior
  default_cache_behavior {
    allowed_methods  = var.allowed_methods
    cached_methods   = var.cached_methods
    target_origin_id = "${var.project_name}-alb-origin"
    compress         = var.compress

    viewer_protocol_policy = var.viewer_protocol_policy

    forwarded_values {
      query_string = true
      headers      = ["Host", "CloudFront-Forwarded-Proto", "X-Forwarded-For", "X-Forwarded-Host"]

      cookies {
        forward = "all"
      }
    }

    min_ttl     = var.min_ttl
    default_ttl = var.default_ttl
    max_ttl     = var.max_ttl
  }

  # Viewer certificate (ACM)
  viewer_certificate {
    acm_certificate_arn      = var.acm_certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }

  # Restrictions
  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  # Access logging (optional)
  dynamic "logging_config" {
    for_each = var.enable_logging && var.log_bucket_name != null && var.log_bucket_name != "" ? [1] : []
    content {
      bucket          = local.log_bucket_id
      prefix          = "${var.project_name}-${var.environment}-cloudfront-logs/"
      include_cookies = false
    }
  }

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-${var.environment}-cloudfront"
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  )
}

