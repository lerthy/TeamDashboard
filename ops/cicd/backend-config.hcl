# ============================================================================
# Terraform Backend Configuration - CICD
# ============================================================================
# This file contains the backend configuration for Terraform state storage.
# DO NOT commit this file to version control.
# ============================================================================

# NOTE: This file contains actual resource names and should NOT be committed to version control.
# Ensure this file is in .gitignore
bucket         = "lerdi-devops-project-state"
key            = "cicd/pipelines/terraform.tfstate"
region         = "us-east-1"
dynamodb_table = "terraform-state-lock"
encrypt        = true

