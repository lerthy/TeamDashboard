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
    # Example: terraform init -backend-config=backend-config.hcl
    # Or: terraform init \
    #     -backend-config="bucket=your-bucket-name" \
    #     -backend-config="key=iac/terraform.tfstate" \
    #     -backend-config="region=us-east-1" \
    #     -backend-config="dynamodb_table=terraform-state-lock"

    encrypt = true
  }

  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

