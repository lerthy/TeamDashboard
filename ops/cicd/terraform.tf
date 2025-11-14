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
    bucket         = "terraform-state-formyproject1191919919" # This will be overridden by -backend-config
    key            = "cicd/pipelines/terraform.tfstate"
    region         = "us-east-1" # This will be overridden by -backend-config
    dynamodb_table = "terraform-state-lock" # This will be overridden by -backend-config
    encrypt        = true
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

