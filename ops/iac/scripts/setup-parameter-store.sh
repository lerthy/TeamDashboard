#!/bin/bash

# ============================================================================
# Setup Parameter Store for Terraform Variables
# ============================================================================
# This script creates Parameter Store parameters from terraform.tfvars values
# ============================================================================

set -e

PREFIX="/team-project-dashboard/staging"
AWS_REGION=${AWS_REGION:-us-east-1}

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}Creating Parameter Store parameters...${NC}"
echo "Prefix: ${PREFIX}"
echo "Region: ${AWS_REGION}"
echo ""

# Function to create or update Parameter Store parameter
put_parameter() {
    local param_name=$1
    local param_value=$2
    local param_type=${3:-String}
    
    # Check if parameter exists
    if aws ssm get-parameter --name "${param_name}" --region "${AWS_REGION}" &>/dev/null 2>&1; then
        echo -e "${YELLOW}Updating: ${param_name}${NC}"
        aws ssm put-parameter \
            --name "${param_name}" \
            --value "${param_value}" \
            --type "${param_type}" \
            --overwrite \
            --region "${AWS_REGION}" \
            --no-cli-pager > /dev/null
    else
        echo -e "${GREEN}Creating: ${param_name}${NC}"
        aws ssm put-parameter \
            --name "${param_name}" \
            --value "${param_value}" \
            --type "${param_type}" \
            --region "${AWS_REGION}" \
            --no-cli-pager > /dev/null
    fi
}

# Check AWS CLI is available
if ! command -v aws &> /dev/null; then
    echo -e "${RED}Error: AWS CLI is not installed or not in PATH${NC}"
    exit 1
fi

# Check AWS credentials
if ! aws sts get-caller-identity &>/dev/null; then
    echo -e "${RED}Error: AWS credentials not configured. Run 'aws configure' first.${NC}"
    exit 1
fi

# Create all parameters based on terraform.tfvars values
# These values match your terraform.tfvars file

put_parameter "${PREFIX}/aws_region" "us-east-1"
put_parameter "${PREFIX}/project_name" "team-project-dashboard"
put_parameter "${PREFIX}/environment" "staging"
put_parameter "${PREFIX}/primary_region" "us-east-1"
put_parameter "${PREFIX}/secondary_region" "eu-north-1"
put_parameter "${PREFIX}/enable_multi_region" "true"
put_parameter "${PREFIX}/vpc_cidr" "10.0.0.0/16"

# List values (stored as JSON strings)
put_parameter "${PREFIX}/public_subnets" "[\"10.0.1.0/24\",\"10.0.2.0/24\"]"
put_parameter "${PREFIX}/private_subnets" "[\"10.0.11.0/24\",\"10.0.12.0/24\"]"
put_parameter "${PREFIX}/azs" "[\"us-east-1a\",\"us-east-1b\"]"
put_parameter "${PREFIX}/sns_notification_emails" "[\"lerdi890@gmail.com\"]"

# Compute Configuration
put_parameter "${PREFIX}/ecr_image_api" "103441327537.dkr.ecr.us-east-1.amazonaws.com/team-project-dashboard-api:latest"
put_parameter "${PREFIX}/api_cpu" "512"
put_parameter "${PREFIX}/api_memory" "1024"
put_parameter "${PREFIX}/api_desired_count" "2"
put_parameter "${PREFIX}/log_retention_days" "7"

# Edge Configuration
put_parameter "${PREFIX}/edge_domain_name" "lerdi.devops.konitron.com"
put_parameter "${PREFIX}/edge_cloudfront_s3_bucket_name" "team-project-dashboard-web-staging-502339147589"

# Database Configuration
put_parameter "${PREFIX}/db_engine" "postgres"
put_parameter "${PREFIX}/db_instance_class" "db.t3.micro"
put_parameter "${PREFIX}/db_name" "teamprojectdashboard"
put_parameter "${PREFIX}/db_username_secret_name" "team-project-dashboard/db/username"
put_parameter "${PREFIX}/db_password_secret_name" "team-project-dashboard/db/password"

# Application Configuration
put_parameter "${PREFIX}/jwt_secret_name" "team-project-dashboard/jwt/secret"

# ALB Configuration
put_parameter "${PREFIX}/alb_name" "team-project-dashboard-alb"
put_parameter "${PREFIX}/alb_api_target_port" "5002"
put_parameter "${PREFIX}/alb_health_check_path_api" "/health"

echo ""
echo -e "${GREEN}✓ All parameters have been created/updated in Parameter Store!${NC}"
echo ""
echo "Verifying a few parameters..."
aws ssm get-parameter --name "${PREFIX}/aws_region" --query 'Parameter.Value' --output text --region "${AWS_REGION}" 2>/dev/null && echo "✓ aws_region" || echo "✗ aws_region"
aws ssm get-parameter --name "${PREFIX}/project_name" --query 'Parameter.Value' --output text --region "${AWS_REGION}" 2>/dev/null && echo "✓ project_name" || echo "✗ project_name"
aws ssm get-parameter --name "${PREFIX}/public_subnets" --query 'Parameter.Value' --output text --region "${AWS_REGION}" 2>/dev/null && echo "✓ public_subnets" || echo "✗ public_subnets"
echo ""
echo "Done! Your CI/CD pipeline should now be able to retrieve these parameters."
