# ============================================================================
# Terraform Remote State Backend Configuration
# ============================================================================
# This configuration sets up a remote backend using S3 for state storage
# and DynamoDB for state locking to support multi-region deployments.
# 
# Backend configuration values are provided via:
# - terraform.tfvars (for variable definitions)
# - backend-config.hcl or -backend-config flags during terraform init
# ============================================================================

terraform {
  backend "s3" {
    # Partial configuration - values provided via backend-config

    encrypt = true
  }

  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.2"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.9"
    }
  }
}

