#!/bin/bash
# Script to populate AWS Systems Manager Parameter Store with Terraform variables
# Usage: ./setup-parameter-store.sh [environment]
# Example: ./setup-parameter-store.sh staging

set -e

ENVIRONMENT=${1:-staging}
PREFIX="/team-project-dashboard/${ENVIRONMENT}"

echo "Setting up Parameter Store variables for environment: ${ENVIRONMENT}"
echo "Prefix: ${PREFIX}"
echo ""

# Function to set parameter
set_param() {
  local param_name=$1
  local param_value=$2
  local param_type=${3:-String}
  
  echo "Setting ${param_name}..."
  aws ssm put-parameter \
    --name "${param_name}" \
    --value "${param_value}" \
    --type "${param_type}" \
    --overwrite \
    --region us-east-1
}

# Read values from terraform.tfvars (if it exists locally)
if [ -f "terraform.tfvars" ]; then
  echo "Reading values from terraform.tfvars..."
  source <(grep -v '^#' terraform.tfvars | grep -v '^$' | sed 's/^[[:space:]]*//' | sed 's/[[:space:]]*$//' | sed 's/^\([^=]*\)=\(.*\)$/export \1=\2/')
else
  echo "Warning: terraform.tfvars not found. You'll need to set values manually."
fi

# Set basic configuration variables
set_param "${PREFIX}/aws_region" "${aws_region:-us-east-1}"
set_param "${PREFIX}/project_name" "${project_name:-team-project-dashboard}"
set_param "${PREFIX}/environment" "${environment:-staging}"
set_param "${PREFIX}/primary_region" "${primary_region:-us-east-1}"
set_param "${PREFIX}/secondary_region" "${secondary_region:-eu-north-1}"
set_param "${PREFIX}/enable_multi_region" "${enable_multi_region:-true}"

# Network configuration (store as JSON for lists)
set_param "${PREFIX}/vpc_cidr" "${vpc_cidr:-10.0.0.0/16}"
set_param "${PREFIX}/public_subnets" "$(echo ${public_subnets[@]} | jq -R -s -c 'split("\n") | map(select(length > 0))')" || set_param "${PREFIX}/public_subnets" '["10.0.1.0/24","10.0.2.0/24"]'
set_param "${PREFIX}/private_subnets" "$(echo ${private_subnets[@]} | jq -R -s -c 'split("\n") | map(select(length > 0))')" || set_param "${PREFIX}/private_subnets" '["10.0.11.0/24","10.0.12.0/24"]'
set_param "${PREFIX}/azs" "$(echo ${azs[@]} | jq -R -s -c 'split("\n") | map(select(length > 0))')" || set_param "${PREFIX}/azs" '["us-east-1a","us-east-1b"]'

# Compute configuration
set_param "${PREFIX}/ecr_image_api" "${ecr_image_api}" "SecureString"
set_param "${PREFIX}/api_cpu" "${api_cpu:-512}"
set_param "${PREFIX}/api_memory" "${api_memory:-1024}"
set_param "${PREFIX}/api_desired_count" "${api_desired_count:-2}"
set_param "${PREFIX}/log_retention_days" "${log_retention_days:-7}"

# Edge configuration
set_param "${PREFIX}/edge_domain_name" "${edge_domain_name}"
set_param "${PREFIX}/edge_cloudfront_s3_bucket_name" "${edge_cloudfront_s3_bucket_name}" "SecureString"

# ALB configuration
set_param "${PREFIX}/alb_name" "${alb_name:-team-project-dashboard-alb}"
set_param "${PREFIX}/alb_api_target_port" "${alb_api_target_port:-5002}"
set_param "${PREFIX}/alb_health_check_path_api" "${alb_health_check_path_api:-/health}"

# Data layer configuration
set_param "${PREFIX}/db_engine" "${db_engine:-postgres}"
set_param "${PREFIX}/db_instance_class" "${db_instance_class:-db.t3.micro}"
set_param "${PREFIX}/db_name" "${db_name:-teamprojectdashboard}"
set_param "${PREFIX}/db_username_secret_name" "${db_username_secret_name}"
set_param "${PREFIX}/db_password_secret_name" "${db_password_secret_name}"
set_param "${PREFIX}/jwt_secret_name" "${jwt_secret_name}"

# Observability - store list as JSON
set_param "${PREFIX}/sns_notification_emails" "$(echo ${sns_notification_emails[@]} | jq -R -s -c 'split("\n") | map(select(length > 0))')" "SecureString" || set_param "${PREFIX}/sns_notification_emails" '["your-email@example.com"]' "SecureString"

echo ""
echo "Parameter Store setup complete!"
echo "Note: Sensitive values (ecr_image_api, edge_cloudfront_s3_bucket_name, sns_notification_emails) are stored as SecureString"
echo ""
echo "To verify, run:"
echo "  aws ssm get-parameter --name ${PREFIX}/project_name --query 'Parameter.Value' --output text"

