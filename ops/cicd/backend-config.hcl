# ============================================================================
# Terraform Backend Configuration - CICD
# ============================================================================
# This file contains the backend configuration for Terraform state storage.
# DO NOT commit this file to version control.
# ============================================================================

bucket         = "lerdi-devops-project-state"
key            = "cicd/pipelines/terraform.tfstate"
region         = "us-east-1"
dynamodb_table = "terraform-state-lock"
encrypt        = true

