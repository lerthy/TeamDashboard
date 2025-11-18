terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
  }

  backend "s3" {
    # Backend configuration must be provided via -backend-config flags or backend-config.hcl
    # Example: terraform init -backend-config="bucket=your-bucket" -backend-config="key=cicd/pipelines/terraform.tfstate" -backend-config="region=us-east-1" -backend-config="dynamodb_table=terraform-state-lock"
    encrypt = true
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_tag_name
      ManagedBy   = "Terraform"
      Environment = "Shared"
    }
  }
}

provider "archive" {
  # Archive provider doesn't require configuration
}

