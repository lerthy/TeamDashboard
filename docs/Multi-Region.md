# Multi-Region Deployment Guide

This guide explains how to deploy the Team Project Dashboard infrastructure to additional AWS regions, creating an exact replica of your primary deployment.

## Overview

The infrastructure supports deployment to multiple AWS regions. Each region deployment:

* Uses a separate Terraform state file
* Can be configured as a standalone deployment or warm-standby
* Creates identical infrastructure (VPC, ECS, RDS, ElastiCache, ALB, etc.)

## Prerequisites

1. **AWS CLI** configured with appropriate credentials
2. **Terraform** >= 1.0 installed
3. **S3 bucket** for Terraform state storage (can use the same bucket as primary region)
4. **DynamoDB table** for Terraform state locking (can use the same table as primary region)
5. **Secrets Manager secrets** in the primary region (will be copied to new region)

## Step-by-Step Deployment

### Step 1: Choose Your Target Region

Select the AWS region where you want to deploy. Example regions:

* `ap-southeast-1` (Singapore)
* `eu-west-1` (Ireland)
* `us-west-2` (Oregon)
* `ap-northeast-1` (Tokyo)

**Note:** Ensure the region supports all required services (RDS, ElastiCache, ECS, etc.)

### Step 2: Create Backend Configuration

Create a backend configuration file for the new region:

```bash
cd ops/iac
cp backend-config.hcl.example backend-config-<region>.hcl
```

Edit the file (e.g., `backend-config-ap-southeast-1.hcl`):

```hcl
bucket         = "your-terraform-state-bucket"
key            = "iac/terraform-<region>.tfstate"  # e.g., terraform-ap-southeast-1.tfstate
region         = "us-east-1"  # State bucket region (can be different from deployment region)
dynamodb_table = "terraform-state-lock"
encrypt        = true
```

**Important:** Use a different `key` value for each region to avoid state conflicts.

### Step 3: Create Region-Specific Variables File

Create a Terraform variables file for the new region:

```bash
cp terraform.tfvars.example terraform-<region>.tfvars
```

Edit the file (e.g., `terraform-ap-southeast-1.tfvars`) with region-specific values:

```hcl
# AWS Configuration
aws_region   = "ap-southeast-1"  # Your target region
project_name = "team-project-dashboard"
environment  = "staging"

# Multi-Region Configuration
# For standalone deployment, set this region as primary
primary_region      = "ap-southeast-1"  # Set to this region for standalone
secondary_region    = "eu-north-1"
enable_multi_region = false  # Set to true only if configuring failover routing

# Network Configuration - Use different CIDR to avoid conflicts
vpc_cidr = "10.2.0.0/16"  # Different from primary (e.g., 10.0.0.0/16)

# Public Subnets
public_subnets = [
  "10.2.1.0/24",
  "10.2.2.0/24"
]

# Private Subnets
private_subnets = [
  "10.2.11.0/24",
  "10.2.12.0/24"
]

# Availability Zones - Region-specific
azs = [
  "ap-southeast-1a",
  "ap-southeast-1b"
]

# DNS Configuration
enable_dns_hostnames = true
enable_dns_support   = true
enable_nat_gateway   = true

# Additional Tags
tags = {
  Project     = "TeamProjectDashboard"
  ManagedBy   = "Terraform"
  Environment = "staging"
}

# Terraform Backend Configuration
terraform_state_bucket     = "your-terraform-state-bucket"
terraform_state_key        = "iac/terraform-<region>.tfstate"
terraform_state_region     = "us-east-1"
terraform_state_lock_table = "terraform-state-lock"

# Compute Configuration
# IMPORTANT: Update ECR image URI to point to the new region
# You'll need to either:
# 1. Replicate ECR images to the new region (if replication is configured)
# 2. Push images directly to the new region's ECR
# 3. Use cross-region image pull (slower but works)
ecr_image_api = "YOUR_ACCOUNT_ID.dkr.ecr.<region>.amazonaws.com/team-project-dashboard-api:latest"

# ECS Task Configuration
api_cpu           = 512
api_memory        = 1024
api_desired_count = 2

# CloudWatch Log Retention
log_retention_days = 7

# ECR Configuration
ecr_image_retention_count = 10
ecr_enable_image_scanning = true
ecr_untagged_image_expiration_days = 7

# Edge Layer Configuration
# NOTE: Edge resources (CloudFront, Route53) are typically only in one region
# If deploying edge resources here, ensure they don't conflict with existing ones
edge_domain_name = "your-domain.com"

# Route53 Configuration - Set to false if using existing hosted zone
edge_route53_create_hosted_zone = false  # Set to false to avoid duplicate hosted zones

# ACM Certificate Configuration
edge_acm_subject_alternative_names = []
edge_acm_validation_method = "DNS"
edge_acm_wait_for_validation = true

# CloudFront Configuration - Set to false if edge is managed in primary region
edge_enable_cloudfront = false  # Set to false to avoid duplicate CloudFront distributions
edge_cloudfront_s3_bucket_name = "your-s3-bucket-name"

# WAF Configuration
edge_waf_name  = "team-project-dashboard-waf"
edge_waf_scope = "CLOUDFRONT"

# Data Layer Configuration
db_engine                      = "postgres"
db_instance_class              = "db.t3.micro"
db_name                        = "teamprojectdashboard"
db_username_secret_name        = "team-project-dashboard/db/username"
db_password_secret_name        = "team-project-dashboard/db/password"
db_allocated_storage           = 20
db_multi_az                    = false
db_backup_retention_period     = 1
rds_enable_cross_region_backup = true

# ElastiCache Configuration
redis_node_type                                = "cache.t3.micro"
redis_num_cache_nodes                          = 1
redis_engine_version                           = "7.0"
redis_snapshot_retention_limit                 = 1
redis_enable_cross_region_snapshot_replication = true

# ALB Configuration
alb_name                  = "team-project-dashboard-alb"
alb_api_target_port       = 5002
alb_health_check_path_api = "/health"

# Observability Configuration
sns_notification_emails = [
  "your-email@example.com"
]

# Application Configuration
jwt_secret_name = "team-project-dashboard/jwt/secret"
```

**Key Configuration Notes:**

* Use different VPC CIDR blocks for each region to avoid conflicts
* Update availability zones to match your target region
* Set `primary_region` to the new region for standalone deployments
* Update `ecr_image_api` to point to ECR in the new region

### Step 4: Copy Secrets to New Region

Before deploying, copy AWS Secrets Manager secrets from the primary region to the new region:

```bash
cd ops/iac
./scripts/copy-secrets-to-region.sh <source-region> <target-region>
```

**Example:**

```bash
./scripts/copy-secrets-to-region.sh us-east-1 ap-southeast-1
```

This script copies:

* Database username secret
* Database password secret
* JWT secret

**Note:** If the script doesn't exist, you can manually copy secrets using AWS CLI:

```bash
# Get secret value from source region
SECRET_VALUE=$(aws secretsmanager get-secret-value \
  --secret-id "team-project-dashboard/db/username" \
  --region us-east-1 \
  --query 'SecretString' \
  --output text)

# Create secret in target region
aws secretsmanager create-secret \
  --name "team-project-dashboard/db/username" \
  --secret-string "$SECRET_VALUE" \
  --region ap-southeast-1
```

Repeat for all required secrets:

* `team-project-dashboard/db/username`
* `team-project-dashboard/db/password`
* `team-project-dashboard/jwt/secret`

### Step 5: Initialize Terraform

Initialize Terraform with the new backend configuration:

```bash
cd ops/iac
terraform init -reconfigure -backend-config=backend-config-<region>.hcl
```

**Example:**

```bash
terraform init -reconfigure -backend-config=backend-config-ap-southeast-1.hcl
```

The `-reconfigure` flag is needed because you're switching to a different backend state file.

### Step 6: Review the Deployment Plan

Review what Terraform will create:

```bash
terraform plan -var-file=terraform-<region>.tfvars
```

**Example:**

```bash
terraform plan -var-file=terraform-ap-southeast-1.tfvars
```

This will show you all resources that will be created. Verify:

* Correct region is being used
* Network CIDR blocks don't conflict
* Resource names are appropriate
* No unexpected changes

### Step 7: Apply the Configuration

Deploy the infrastructure:

```bash
terraform apply -var-file=terraform-<region>.tfvars
```

For automated deployment (no confirmation prompt):

```bash
terraform apply -var-file=terraform-<region>.tfvars -auto-approve
```

**Deployment Time:** The initial deployment typically takes 15-20 minutes, with most time spent on:

* NAT Gateways (1-2 minutes)
* RDS database (10-15 minutes)
* ElastiCache cluster (10-15 minutes)
* ALB (2-3 minutes)

### Step 8: Verify Deployment

After deployment completes, verify resources:

1. **Check ECS Cluster:**
   ```bash
   aws ecs list-clusters --region <region>
   ```

2. **Check RDS Instance:**
   ```bash
   aws rds describe-db-instances --region <region> \
     --query 'DBInstances[?DBInstanceIdentifier==`team-project-dashboard-db-staging`]'
   ```

3. **Check ElastiCache:**
   ```bash
   aws elasticache describe-replication-groups --region <region> \
     --query 'ReplicationGroups[?ReplicationGroupId==`team-project-dashboard-redis-staging`]'
   ```

4. **Check ALB:**
   ```bash
   aws elbv2 describe-load-balancers --region <region> \
     --query 'LoadBalancers[?LoadBalancerName==`team-project-dashboard-alb`]'
   ```

## Post-Deployment Steps

### 1. Push Docker Images to ECR

If you haven't already, push your Docker images to ECR in the new region:

```bash
# Get login token
aws ecr get-login-password --region <region> | \
  docker login --username AWS --password-stdin \
  <account-id>.dkr.ecr.<region>.amazonaws.com

# Tag your image
docker tag team-project-dashboard-api:latest \
  <account-id>.dkr.ecr.<region>.amazonaws.com/team-project-dashboard-api:latest

# Push to ECR
docker push <account-id>.dkr.ecr.<region>.amazonaws.com/team-project-dashboard-api:latest
```

### 2. Update ECS Service (if needed)

If you need to update the ECS service with a new image:

```bash
aws ecs update-service \
  --cluster team-project-dashboard-staging-cluster \
  --service team-project-dashboard-staging-api \
  --force-new-deployment \
  --region <region>
```

### 3. Configure DNS (if needed)

If you want to use the new region for DNS routing:

1. Get the ALB DNS name from Terraform outputs:
   ```bash
   terraform output -var-file=terraform-<region>.tfvars
   ```

2. Update Route53 records to point to the new ALB (or configure failover routing)

## Important Notes

### Region-Specific Considerations

1. **WAF for CloudFront:**
   * WAF with `CLOUDFRONT` scope can only be created in `us-east-1`
   * For other regions, WAF creation is automatically skipped
   * This is an AWS limitation, not a configuration issue

2. **PostgreSQL Engine Versions:**
   * Different regions may have different available PostgreSQL versions
   * The configuration uses AWS default version if specific version isn't available
   * Check available versions: `aws rds describe-db-engine-versions --engine postgres --region <region>`

3. **IAM Roles:**
   * IAM roles are global, but we use region-specific names to avoid conflicts
   * Format: `tpd-<environment>-ecs-<type>-<region>`

4. **S3 Bucket Names:**
   * Bucket names must be globally unique and ≤63 characters
   * Backup bucket names are automatically shortened to meet limits

### State Management

* Each region uses a **separate state file** in S3
* State files are stored at: `iac/terraform-<region>.tfstate`
* The same DynamoDB lock table is used for all regions
* Always specify the correct `-var-file` when running Terraform commands

### Cost Considerations

* Each region deployment creates independent resources
* RDS, ElastiCache, and NAT Gateways incur ongoing costs
* Consider using warm-standby configuration for cost optimization
* Monitor costs in AWS Cost Explorer

## Required Code Changes for Multi-Region Support

The following changes were made to the Terraform codebase to support multi-region deployments. These are already implemented in the codebase, but documented here for reference:

### 1. S3 Bucket Name Length Fix

**Location:** `ops/iac/modules/data/elasticache_backup.tf` and `ops/iac/modules/data/rds_backup_replication.tf`

**Issue:** S3 bucket names must be ≤63 characters. The original bucket names exceeded this limit for regions with longer names (e.g., `ap-southeast-1`).

**Fix:** Shortened bucket name format:

* Before: `${var.project_name}-elasticache-snapshots-${var.environment}-${data.aws_region.current.name}`
* After: `tpd-ec-snap-${var.environment}-${replace(data.aws_region.current.name, "-", "")}`

**Example:**
* ElastiCache: `tpd-ec-snap-staging-apsoutheast1`
* RDS: `tpd-rds-backup-staging-apsoutheast1`

### 2. IAM Role Names Made Region-Specific

**Location:** `ops/iac/modules/compute/main.tf`

**Issue:** IAM roles are global resources. Using the same role name across regions caused conflicts.

**Fix:** Added region identifier to role names:

* Before: `${var.project_name}-${var.environment}-ecs-task-execution-role`
* After: `tpd-${var.environment}-ecs-exec-${replace(data.aws_region.current.name, "-", "")}`

**Example:**
* `tpd-staging-ecs-exec-apsoutheast1`
* `tpd-staging-ecs-task-apsoutheast1`

### 3. PostgreSQL Engine Version

**Location:** `ops/iac/modules/data/main.tf`

**Issue:** Different AWS regions support different PostgreSQL versions. Hardcoded version (15.8) wasn't available in all regions.

**Fix:** Removed hardcoded engine version to use AWS default:

* Before: `engine_version = var.db_engine == "postgres" ? "15.8" : "8.0.35"`
* After: Engine version line commented out, allowing AWS to use default version for the region

**Note:** If you need a specific version, check available versions for your region:

```bash
aws rds describe-db-engine-versions --engine postgres --region <region>
```

### 4. WAF for CloudFront Scope

**Location:** `ops/iac/modules/edge/main.tf`, `ops/iac/modules/edge/variables.tf`, `ops/iac/modules/edge/outputs.tf`

**Issue:** WAF with `CLOUDFRONT` scope can only be created in `us-east-1` region (AWS limitation).

**Fix:** Conditionally create WAF only in us-east-1:

* Added `aws_region` variable to edge module
* WAF module creation: `count = var.waf_scope == "CLOUDFRONT" && var.aws_region != "us-east-1" ? 0 : 1`
* Updated outputs to handle conditional WAF: `length(module.waf) > 0 ? module.waf[0].web_acl_arn : null`

### 5. RDS Final Snapshot Configuration

**Location:** `ops/iac/terraform-<region>.tfvars`

**Issue:** RDS instances created with `skip_final_snapshot = false` require a `final_snapshot_identifier` when destroying, which can cause destroy operations to fail.

**Fix:** Add to your region-specific tfvars file:

```hcl
db_skip_final_snapshot = true  # Set to true to allow destruction without final snapshot
db_deletion_protection  = false # Set to false to allow destruction
```

**Important:**

* For production, you may want `skip_final_snapshot = false` and provide a snapshot identifier
* For staging/test environments, `skip_final_snapshot = true` is acceptable
* Always set `db_deletion_protection = false` if you plan to destroy the infrastructure

### 6. Secrets Manager Secrets

**Location:** `ops/iac/scripts/copy-secrets-to-region.sh` (created)

**Issue:** Secrets Manager secrets are region-specific. New region deployments need secrets to exist in that region.

**Fix:** Created script to copy secrets between regions:

* Script location: `ops/iac/scripts/copy-secrets-to-region.sh`
* Usage: `./scripts/copy-secrets-to-region.sh <source-region> <target-region>`
* Copies: Database username, password, and JWT secrets

## Summary of File Changes

| File | Change | Purpose |
|------|--------|---------|
| `modules/data/elasticache_backup.tf` | Shortened bucket name | Fix 63-char S3 bucket limit |
| `modules/data/rds_backup_replication.tf` | Shortened bucket name | Fix 63-char S3 bucket limit |
| `modules/compute/main.tf` | Region-specific IAM role names | Avoid global IAM conflicts |
| `modules/data/main.tf` | Removed hardcoded PostgreSQL version | Support region-specific versions |
| `modules/edge/main.tf` | Conditional WAF creation | Skip WAF in non-us-east-1 regions |
| `modules/edge/variables.tf` | Added `aws_region` variable | Support conditional WAF logic |
| `modules/edge/outputs.tf` | Conditional WAF outputs | Handle optional WAF module |
| `main.tf` | Pass `aws_region` to edge module | Enable conditional WAF |
| `scripts/copy-secrets-to-region.sh` | New script | Copy secrets between regions |

## Troubleshooting

### Error: "Role already exists"

**Problem:** IAM role with the same name exists globally.

**Solution:** The configuration now uses region-specific role names. If you still see this error, check if roles from a previous deployment exist and delete them if needed.

### Error: "Cannot find version X for postgres"

**Problem:** The specified PostgreSQL version isn't available in the target region.

**Solution:** The configuration now uses AWS default version. If you need a specific version, check available versions for your region and update the configuration.

### Error: "WAF CLOUDFRONT scope not valid"

**Problem:** WAF with CloudFront scope can only be created in us-east-1.

**Solution:** This is expected behavior. WAF creation is automatically skipped in non-us-east-1 regions.

### Error: "Secrets not found"

**Problem:** Secrets don't exist in the target region.

**Solution:** Run the `copy-secrets-to-region.sh` script or manually copy secrets using AWS CLI (see Step 4).

### Error: "State lock"

**Problem:** Another Terraform operation is in progress.

**Solution:** Wait for the operation to complete, or force unlock if needed:

```bash
terraform force-unlock <lock-id>
```

### Error: "final_snapshot_identifier is required when skip_final_snapshot is false"

**Problem:** RDS instance was created with `skip_final_snapshot = false`, but no final snapshot identifier is provided during destroy.

**Solution:**

1. Update the RDS instance configuration first:
   ```bash
   terraform apply -var-file=terraform-<region>.tfvars -target='module.data.aws_db_instance.main[0]'
   ```
   This updates the instance with `skip_final_snapshot = true` and `deletion_protection = false`.

2. Then run destroy:
   ```bash
   terraform destroy -var-file=terraform-<region>.tfvars
   ```

**Prevention:** Always set these values in your region-specific tfvars file:

```hcl
db_skip_final_snapshot = true
db_deletion_protection = false
```

## Destroying Infrastructure

To completely remove infrastructure from a region:

### Step 1: Update RDS Configuration (if needed)

If your RDS instance has `skip_final_snapshot = false`, update it first:

```bash
cd ops/iac
terraform apply -var-file=terraform-<region>.tffvars -target='module.data.aws_db_instance.main[0]'
```

Ensure your tfvars file has:

```hcl
db_skip_final_snapshot = true
db_deletion_protection = false
```

### Step 2: Destroy Infrastructure

```bash
terraform destroy -var-file=terraform-<region>.tfvars
```

For automated destruction (no confirmation):

```bash
terraform destroy -var-file=terraform-<region>.tfvars -auto-approve
```

**Destroy Time:** Typically takes 10-15 minutes:

* ECS service: 1-2 minutes
* ALB: 2-3 minutes
* ElastiCache: 10-15 minutes
* RDS: 5-10 minutes (if skip_final_snapshot = true)
* Network resources: 1-2 minutes

### Step 3: Clean Up State File (Optional)

After successful destruction, you can optionally remove the state file from S3:

```bash
aws s3 rm s3://<your-state-bucket>/iac/terraform-<region>.tfstate
```

**Note:** The state file is automatically cleaned up if you destroy all resources, but the empty state file may remain in S3.

### Step 4: Clean Up Secrets (Optional)

If you want to remove secrets from the destroyed region:

```bash
aws secretsmanager delete-secret \
  --secret-id "team-project-dashboard/db/username" \
  --region <region> \
  --force-delete-without-recovery

aws secretsmanager delete-secret \
  --secret-id "team-project-dashboard/db/password" \
  --region <region> \
  --force-delete-without-recovery

aws secretsmanager delete-secret \
  --secret-id "team-project-dashboard/jwt/secret" \
  --region <region> \
  --force-delete-without-recovery
```

**Warning:** Only delete secrets if you're sure you won't need them again. If you plan to redeploy, keep the secrets.

## Example: Complete Deployment to ap-southeast-1

Here's a complete example for deploying to Singapore:

```bash
# 1. Create backend config
cat > backend-config-ap-southeast-1.hcl <<EOF
bucket         = "lerdi-devops-project-state"
key            = "iac/terraform-ap-southeast-1.tfstate"
region         = "us-east-1"
dynamodb_table = "terraform-state-lock"
encrypt        = true
EOF

# 2. Create variables file (edit terraform-ap-southeast-1.tfvars with your values)

# 3. Copy secrets
./scripts/copy-secrets-to-region.sh us-east-1 ap-southeast-1

# 4. Initialize
terraform init -reconfigure -backend-config=backend-config-ap-southeast-1.hcl

# 5. Plan
terraform plan -var-file=terraform-ap-southeast-1.tfvars

# 6. Apply
terraform apply -var-file=terraform-ap-southeast-1.tfvars
```

## Switching Between Regions

To work with different regions, always specify the correct backend config and variables file:

```bash
# For us-east-1 (primary)
terraform init -backend-config=backend-config.hcl
terraform plan -var-file=terraform.tfvars

# For ap-southeast-1
terraform init -reconfigure -backend-config=backend-config-ap-southeast-1.hcl
terraform plan -var-file=terraform-ap-southeast-1.tfvars

# For eu-north-1
terraform init -reconfigure -backend-config=backend-config-eu-north-1.hcl
terraform plan -var-file=terraform-eu-north-1.tfvars
```

## Additional Resources

* [Terraform AWS Provider Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
* [AWS Multi-Region Best Practices](https://docs.aws.amazon.com/wellarchitected/latest/reliability-pillar/multi-region-architecture.html)
* [Terraform State Management](https://www.terraform.io/docs/language/state/index.html)

## Support

For issues or questions:

1. Check the troubleshooting section above
2. Review Terraform plan output for specific errors
3. Check AWS CloudWatch logs for service-specific issues
4. Verify IAM permissions for Terraform execution

