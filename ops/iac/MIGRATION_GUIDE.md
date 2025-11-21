# Migration Guide: Moving from terraform.tfvars to Parameter Store

## Overview
This guide helps you migrate from committing `terraform.tfvars` to using AWS Systems Manager Parameter Store for secure variable management.

## Why Migrate?
- `terraform.tfvars` contains sensitive values (account IDs, emails, resource IDs)
- Committing sensitive data to version control is a security risk
- Parameter Store provides encryption and access control

## Migration Steps

### Step 1: Set Up Parameter Store Variables

#### Option A: Use the Setup Script (Recommended)
```bash
cd ops/iac
chmod +x scripts/setup-parameter-store.sh
./scripts/setup-parameter-store.sh staging
```

#### Option B: Manual Setup
Store each variable in Parameter Store:

```bash
# Basic variables
aws ssm put-parameter --name "/team-project-dashboard/staging/aws_region" --value "us-east-1" --type "String"
aws ssm put-parameter --name "/team-project-dashboard/staging/project_name" --value "team-project-dashboard" --type "String"

# Sensitive variables (use SecureString)
aws ssm put-parameter --name "/team-project-dashboard/staging/ecr_image_api" \
  --value "103441327537.dkr.ecr.us-east-1.amazonaws.com/team-project-dashboard-api:latest" \
  --type "SecureString"

# List variables (store as JSON)
aws ssm put-parameter --name "/team-project-dashboard/staging/sns_notification_emails" \
  --value '["lerdi890@gmail.com"]' \
  --type "SecureString"
```

### Step 2: Update .gitignore
The `.gitignore` files have been updated to exclude `terraform.tfvars`. Verify:
- Root `.gitignore` no longer has `!ops/iac/terraform.tfvars`
- `ops/iac/.gitignore` no longer has `!terraform.tfvars`

### Step 3: Remove terraform.tfvars from Git
```bash
# Remove from git tracking (but keep local file)
git rm --cached ops/iac/terraform.tfvars
git rm --cached ops/cicd/terraform.tfvars

# Commit the removal
git commit -m "Remove terraform.tfvars from version control - using Parameter Store"
```

### Step 4: Update IAM Permissions
The CodeBuild IAM role has been updated with SSM permissions. Deploy the updated CI/CD infrastructure:
```bash
cd ops/cicd
terraform apply
```

### Step 5: Test the Pipeline
1. Push changes to trigger the pipeline
2. Verify the buildspec retrieves variables from Parameter Store
3. Check CloudWatch logs if issues occur

## For Local Development

1. **Keep terraform.tfvars locally** (it's now in .gitignore):
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars with your local values
   ```

2. **Or use environment variables**:
   ```bash
   export TF_VAR_aws_region="us-east-1"
   export TF_VAR_project_name="team-project-dashboard"
   # ... etc
   terraform plan
   ```

3. **Or use Parameter Store locally** (if you have AWS credentials):
   ```bash
   # The buildspec script can be adapted for local use
   source <(cat buildspecs-infra/terraform-plan-staging.yml | grep -A 50 "get_param")
   terraform plan
   ```

## Troubleshooting

### Pipeline fails with "Parameter not found"
- Verify parameters exist: `aws ssm get-parameter --name "/team-project-dashboard/staging/project_name"`
- Check IAM permissions for CodeBuild role
- Verify parameter path matches buildspec prefix

### Variables not being set
- Check CloudWatch logs for the buildspec execution
- Verify parameter names match exactly (case-sensitive)
- For list/map variables, ensure they're stored as JSON strings

### Local development issues
- Ensure `terraform.tfvars` exists locally (it's gitignored)
- Or set `TF_VAR_*` environment variables
- Check `terraform.tfvars.example` for variable names

## Security Best Practices

1. **Use SecureString for sensitive values**:
   - Account IDs
   - Email addresses
   - Resource IDs
   - Any values that shouldn't be visible in logs

2. **Use KMS encryption**:
   - Create a KMS key for Parameter Store
   - Update IAM policy to allow decryption with that key only

3. **Limit IAM access**:
   - CodeBuild role should only read parameters under `/team-project-dashboard/*`
   - Use least privilege principle

4. **Rotate sensitive values**:
   - Regularly update account IDs, emails, etc.
   - Use Parameter Store versioning to track changes

## Rollback Plan

If you need to rollback:
1. Re-add `!terraform.tfvars` to `.gitignore` files
2. Commit `terraform.tfvars` again
3. Revert buildspec changes to use `-var-file=terraform.tfvars`
4. Remove SSM permissions from IAM role (optional)

