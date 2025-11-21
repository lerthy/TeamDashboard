# Terraform Variables Management Guide

## Current Issue
The `terraform.tfvars` file contains sensitive values (account IDs, emails, resource IDs) and should NOT be committed to version control.

## Solution: Use Environment Variables

Terraform automatically reads environment variables prefixed with `TF_VAR_`. For example:
- `TF_VAR_aws_region` maps to `var.aws_region`
- `TF_VAR_project_name` maps to `var.project_name`
- `TF_VAR_sns_notification_emails` maps to `var.sns_notification_emails` (for lists, use JSON format)

## Recommended Approach: AWS Systems Manager Parameter Store

Store sensitive values in Parameter Store and retrieve them in buildspecs.

### Step 1: Store Variables in Parameter Store

Store variables as SecureString parameters (encrypted with KMS):

```bash
# Store individual variables
aws ssm put-parameter \
  --name "/team-project-dashboard/staging/aws_region" \
  --value "us-east-1" \
  --type "String"

aws ssm put-parameter \
  --name "/team-project-dashboard/staging/project_name" \
  --value "team-project-dashboard" \
  --type "String"

# Store sensitive values as SecureString
aws ssm put-parameter \
  --name "/team-project-dashboard/staging/ecr_image_api" \
  --value "103441327537.dkr.ecr.us-east-1.amazonaws.com/team-project-dashboard-api:latest" \
  --type "SecureString"

aws ssm put-parameter \
  --name "/team-project-dashboard/staging/sns_notification_emails" \
  --value '["lerdi890@gmail.com"]' \
  --type "SecureString"
```

### Step 2: Update Buildspecs to Retrieve from Parameter Store

The buildspecs will retrieve values and set them as environment variables.

### Step 3: Update .gitignore

Ensure `terraform.tfvars` is in `.gitignore` (remove exceptions).

## Alternative: Direct Environment Variables in CodeBuild

You can also set environment variables directly in the CodeBuild project configuration (see `ops/cicd/codebuild.tf`).

## For Local Development

1. Copy `terraform.tfvars.example` to `terraform.tfvars`
2. Fill in your values
3. `terraform.tfvars` will be ignored by git (already in .gitignore)

