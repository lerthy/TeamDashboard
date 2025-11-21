# ============================================================================
# Terraform Backend Configuration - Secondary Region (eu-north-1)
# ============================================================================
# This file contains the backend configuration for Terraform state storage
# for the secondary region deployment.
# NOTE: This file contains actual resource names and should NOT be committed to version control.
# Ensure this file is in .gitignore
# ============================================================================

bucket         = "lerdi-devops-project-state"
key            = "iac/terraform-eu-north-1.tfstate"
region         = "us-east-1"
dynamodb_table = "terraform-state-lock"
encrypt        = true

