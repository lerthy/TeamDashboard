# CodePipeline Terraform Infrastructure

This directory contains Terraform configuration for AWS CodePipeline CI/CD pipelines that automate infrastructure provisioning and application deployment.

## Overview

Three pipelines are defined:

1. **Infra Pipeline**: Provisions AWS infrastructure via Terraform
2. **Frontend Pipeline**: Builds and deploys static frontend to S3/CloudFront
3. **Backend Pipeline**: Builds Docker images and deploys to ECS

Each pipeline follows the same stage pattern:
- Source → Build → Deploy to Staging → Test → Approval → Deploy to Production → Notify

## Prerequisites

1. AWS CLI configured with appropriate credentials
2. Terraform >= 1.0 installed
3. CodeStar connection configured for GitHub (ARN provided in variables)
4. Terraform state bucket and DynamoDB table created (or use existing ones)
5. Buildspec files created in their respective directories (see Buildspec Files section below)

## File Structure

```
ops/cicd/
├── main.tf                 # Main pipeline resources
├── variables.tf            # Input variables
├── outputs.tf              # Output values
├── iam.tf                  # IAM roles and policies
├── codebuild.tf            # CodeBuild project definitions
├── sns.tf                  # SNS topics for notifications
├── terraform.tf            # Terraform backend and provider config
├── terraform.tfvars.example # Example variables file
└── README.md               # This file

ops/iac/buildspecs-infra/   # Infrastructure buildspecs
├── infra-build.yml
├── terraform-plan-staging.yml
├── terraform-apply-staging.yml
├── terraform-plan-production.yml
└── terraform-apply-production.yml

packages/web/buildspecs-web/  # Frontend buildspecs
├── frontend-build.yml
├── frontend-deploy-staging.yml
└── frontend-deploy-production.yml

packages/api/buildspecs-api/  # Backend buildspecs
├── backend-build.yml
├── backend-deploy-staging.yml
├── backend-deploy-production.yml
└── health-check.yml
```

## Buildspec Files

The CodeBuild projects reference buildspec files organized by component. These files define the build commands for each CodeBuild project.

### Infrastructure Buildspecs (`ops/iac/buildspecs-infra/`)
- `infra-build.yml` - Infrastructure build with Terraform and security scans
- `terraform-plan-staging.yml` - Terraform plan for staging
- `terraform-apply-staging.yml` - Terraform apply for staging
- `terraform-plan-production.yml` - Terraform plan for production
- `terraform-apply-production.yml` - Terraform apply for production

### Frontend Buildspecs (`packages/web/buildspecs-web/`)
- `frontend-build.yml` - Frontend static asset build
- `frontend-deploy-staging.yml` - Frontend deployment to S3 staging
- `frontend-deploy-production.yml` - Frontend deployment to S3 production

### Backend Buildspecs (`packages/api/buildspecs-api/`)
- `backend-build.yml` - Backend Docker image build and ECR push
- `backend-deploy-staging.yml` - Backend deployment to ECS staging
- `backend-deploy-production.yml` - Backend deployment to ECS production
- `health-check.yml` - Health check endpoint validation

**Important**: These buildspec files must be created before deploying the pipelines. They should be committed to the repository so CodeBuild can access them. All buildspecs use environment variables and avoid hardcoded AWS values.

## Setup Instructions

### 1. Create Buildspec Files

Create the buildspec directories and files in their respective locations:
- `ops/iac/buildspecs-infra/` - Infrastructure buildspecs
- `packages/web/buildspecs-web/` - Frontend buildspecs
- `packages/api/buildspecs-api/` - Backend buildspecs

See the Buildspec Files section above for the complete list of required files.

### 2. Configure Variables

Copy the example variables file and update with your values:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and update:
- CodeStar connection ARN
- GitHub repository owner and name
- AWS region
- ECR repository names
- ECS cluster and service names
- S3 bucket names
- CloudFront distribution IDs (if available)
- ALB endpoint URLs (if available)
- Terraform backend configuration (bucket, region, DynamoDB table)
- SNS notification emails (optional)
- Project name and tag name

### 3. Initialize Terraform

```bash
terraform init
```

### 4. Review the Plan

```bash
terraform plan
```

### 5. Apply the Configuration

```bash
terraform apply
```

## Pipeline Details

### Infrastructure Pipeline

- **Source**: Monitors GitHub repository for changes
- **Build**: Runs Terraform init, security scans (Checkov, TFLint), and validation
- **Deploy Staging**: Runs Terraform plan and apply for staging environment
- **Test**: Validates infrastructure deployment
- **Approval**: Manual approval required before production
- **Deploy Production**: Runs Terraform plan and apply for production environment
- **Notify**: Sends SNS notification

### Frontend Pipeline

- **Source**: Monitors GitHub repository for changes in `packages/web/`
- **Build**: Runs `npm run build` to create static assets
- **Deploy Staging**: Uploads to S3 staging bucket and invalidates CloudFront
- **Test**: Health check on staging CloudFront endpoint
- **Approval**: Manual approval required
- **Deploy Production**: Uploads to S3 production bucket and invalidates CloudFront
- **Notify**: Sends SNS notification

### Backend Pipeline

- **Source**: Monitors GitHub repository for changes in `packages/api/`
- **Build**: Builds Docker image and pushes to ECR
- **Deploy Staging**: Updates ECS service in staging cluster
- **Test**: Health check on staging ALB endpoint (`/health`)
- **Approval**: Manual approval required
- **Deploy Production**: Updates ECS service in production cluster
- **Post-Deploy Validation**: Health check on production ALB endpoint
- **Notify**: Sends SNS notification

## IAM Roles

The configuration creates the following IAM roles:

- **CodePipeline Role**: Allows CodePipeline to manage resources and invoke CodeBuild
- **CodeBuild Role**: Permissions for building, deploying, and accessing AWS services
- **Terraform Execution Role**: Broad permissions for Terraform to provision infrastructure
- **Lambda Notifier Role**: Permissions for Lambda to send SNS notifications

## SNS Notifications

An SNS topic is created for pipeline notifications. To subscribe:

1. After applying Terraform, find the SNS topic ARN in outputs
2. Subscribe email addresses or configure Slack integration
3. Confirm subscriptions via email

## Artifacts

Pipeline artifacts are stored in an S3 bucket created by this configuration:
- Bucket name: `{project_name}-pipeline-artifacts`
- Versioning enabled
- Server-side encryption enabled

## Health Checks

Health checks are performed using CodeBuild projects that:
- Make HTTP requests to `/health` endpoints
- Fail the pipeline if status code is not 200
- Support both ALB and CloudFront endpoints

## Troubleshooting

### Pipeline Fails at Source Stage

- Verify CodeStar connection is active
- Check GitHub repository access
- Ensure branch name is correct

### Terraform Apply Fails

- Verify Terraform state bucket exists and is accessible
- Check IAM permissions for Terraform execution role
- Review Terraform code in `ops/iac/` directory

### Health Check Fails

- Verify ALB/CloudFront endpoints are correct
- Check security groups allow traffic from CodeBuild
- Ensure `/health` endpoint is implemented in application

### Lambda Notification Fails

- Check Lambda function logs in CloudWatch
- Verify SNS topic ARN is correct
- Ensure Lambda has permissions to publish to SNS

## Outputs

After applying, you can view outputs:

```bash
terraform output
```

Key outputs:
- Pipeline ARNs and names
- SNS topic ARN
- CodeBuild project ARNs
- Artifact store bucket name

## Cleanup

To destroy all resources:

```bash
terraform destroy
```

**Warning**: This will delete all pipelines, CodeBuild projects, IAM roles, and the SNS topic. Make sure you want to do this!

## Notes

- Terraform infrastructure code is expected to exist in `ops/iac/`
- State files are stored in S3 bucket configured via `terraform_backend_bucket` variable
- DynamoDB table configured via `terraform_backend_dynamodb_table` variable is used for state locking
- All resources are tagged with project name (from `project_tag_name` variable) and "ManagedBy: Terraform"
- No hardcoded values - all configuration is via variables in `terraform.tfvars`

