# ============================================================================
# Terraform Backend Configuration
# ============================================================================
# This file contains the backend configuration for Terraform state storage.
# DO NOT commit this file to version control.
# ============================================================================

bucket         = "terraform-state-formyproject1191919919"
key            = "iac/terraform.tfstate"
region         = "us-east-1"
dynamodb_table = "terraform-state-lock"
encrypt        = true

