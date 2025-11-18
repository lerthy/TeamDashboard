# ============================================================================
# Multi-Region Infrastructure Orchestration
# ============================================================================
# This file orchestrates the deployment of infrastructure across multiple regions
# for warm-standby architecture. Resources are deployed in both primary and
# secondary regions with appropriate configuration.
# ============================================================================

# AWS Provider for secondary region (eu-north-1)
provider "aws" {
  alias  = "eu_north_1"
  region = "eu-north-1"

  default_tags {
    tags = {
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  }
}

# Local values for region configuration
locals {
  primary_region   = var.primary_region
  secondary_region = var.secondary_region
  current_region   = var.aws_region

  # Determine if current deployment is primary or secondary
  is_primary_region = var.aws_region == var.primary_region

  # Region-specific configurations
  regions = {
    primary = {
      provider_alias     = null
      is_primary         = true
      desired_count      = var.api_desired_count
      vpc_cidr           = var.vpc_cidr
      public_subnets     = var.public_subnets
      private_subnets    = var.private_subnets
      azs                = var.azs
    }
    secondary = {
      provider_alias     = "eu_north_1"
      is_primary         = false
      desired_count      = var.secondary_region_desired_count
      vpc_cidr           = var.secondary_region_vpc_cidr != null ? var.secondary_region_vpc_cidr : var.vpc_cidr
      public_subnets     = var.secondary_region_public_subnets != null ? var.secondary_region_public_subnets : var.public_subnets
      private_subnets    = var.secondary_region_private_subnets != null ? var.secondary_region_private_subnets : var.private_subnets
      azs                = var.secondary_region_azs != null ? var.secondary_region_azs : var.azs
    }
  }
}

# Note: The actual region-specific modules will be created in main.tf
# This file provides the provider and local configuration

