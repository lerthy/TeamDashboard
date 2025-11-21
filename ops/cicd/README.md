# CodePipeline Terraform Infrastructure

This directory contains Terraform configuration for AWS CodePipeline CI/CD pipelines that automate infrastructure provisioning and application deployment.

## Overview//

Three pipelines are defined:

1. **Infra Pipeline**: Provisions AWS infrastructure via Terraform
2. **Frontend Pipeline**: Builds and deploys static frontend to S3/CloudFront
3. **Backend Pipeline**: Builds Docker images and deploys to ECS

Each pipeline follows the same stage pattern:
- Source → Build → Deploy to Staging → Test → Notify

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
└── terraform-apply-staging.yml

packages/web/buildspecs-web/  # Frontend buildspecs
├── frontend-build.yml
└── frontend-deploy-staging.yml

packages/api/buildspecs-api/  # Backend buildspecs
├── backend-build.yml
├── backend-deploy-staging.yml
└── health-check.yml
```

## Buildspec Files

The CodeBuild projects reference buildspec files organized by component. These files define the build commands for each CodeBuild project.

### Infrastructure Buildspecs (`ops/iac/buildspecs-infra/`)
- `infra-build.yml` - Infrastructure build with Terraform and security scans
- `terraform-plan-staging.yml` - Terraform plan for staging
- `terraform-apply-staging.yml` - Terraform apply for staging

### Frontend Buildspecs (`packages/web/buildspecs-web/`)
- `frontend-build.yml` - Frontend static asset build
- `frontend-deploy-staging.yml` - Frontend deployment to S3 staging

### Backend Buildspecs (`packages/api/buildspecs-api/`)
- `backend-build.yml` - Backend Docker image build and ECR push
- `backend-deploy-staging.yml` - Backend deployment to ECS staging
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
- **Notify**: Sends SNS notification

### Frontend Pipeline

- **Source**: Monitors GitHub repository for changes in `packages/web/`
- **Build**: Runs `npm run build` to create static assets
- **Deploy Staging**: Uploads to S3 staging bucket and invalidates CloudFront
- **Notify**: Sends SNS notification

### Backend Pipeline

- **Source**: Monitors GitHub repository for changes in `packages/api/`
- **Build**: Builds Docker image and pushes to ECR
- **Deploy Staging**: Updates ECS service in staging cluster
- **Test**: Health check on staging ALB endpoint (`/health`)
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

## Terraform Version

The pipelines use Terraform version **1.12.2** as specified in the CodeBuild environment variables. 

**Important**: Before triggering pipelines, verify that Terraform 1.12.2 is the correct version for your infrastructure code. Check the [Terraform releases page](https://releases.hashicorp.com/terraform/) to ensure compatibility.

To update the Terraform version, modify the `TERRAFORM_VERSION` environment variable in `codebuild.tf` for all CodeBuild projects that use Terraform.

## Terraform Variables (terraform.tfvars) Handling

The infrastructure Terraform buildspecs require a `terraform.tfvars` file in the `ops/iac/` directory. 

**Current Implementation**: `terraform.tfvars` is **committed to the repository** after verification that it contains no sensitive data. The file only contains:
- Configuration values (regions, instance types, resource names)
- References to AWS Secrets Manager (secret names, not actual secrets)
- Public identifiers (account IDs, domain names)

**Security Note**: Actual credentials (database passwords, etc.) are stored securely in AWS Secrets Manager and are referenced by name only in `terraform.tfvars`. The buildspecs will automatically find `terraform.tfvars` in the repository during pipeline execution.

### Alternative Options (if you need to store sensitive values)

If you need to add sensitive values in the future, you can use one of these approaches:

**Option 1: Store in S3**
1. Upload sensitive `terraform.tfvars` to an S3 bucket
2. Modify buildspecs to download the file before Terraform init
3. Ensure CodeBuild role has `s3:GetObject` permission

**Option 2: Use AWS Systems Manager Parameter Store**
1. Store variables as parameters in Parameter Store (encrypted with KMS)
2. Modify buildspecs to retrieve and create `terraform.tfvars`
3. Ensure CodeBuild role has `ssm:GetParameter` permission

## Pre-Trigger Verification Checklist

Before triggering any pipeline, verify the following:

### Infrastructure Prerequisites

- [ ] **Terraform State Bucket**: S3 bucket `lerdi-devops-project-state` (or value from `terraform_backend_bucket`) exists and is accessible
- [ ] **DynamoDB Lock Table**: Table `terraform-state-lock` (or value from `terraform_backend_dynamodb_table`) exists with partition key `LockID` (String)
- [ ] **CodeStar Connection**: Connection ARN is valid and connection status is "Available" in AWS Console
- [ ] **terraform.tfvars**: File exists in `ops/iac/` directory (committed to repository - verified no sensitive data)
- [ ] **Terraform Version**: Verify Terraform 1.12.2 is compatible with your infrastructure code

### Application Prerequisites (for Backend/Frontend Pipelines)

- [ ] **ECR Repositories**: 
  - Repository `team-project-dashboard-api` (or value from `ecr_repository_api`) exists
  - Repository `team-project-dashboard-web` (or value from `ecr_repository_web`) exists (if used)
- [ ] **ECS Cluster**: Cluster `team-project-dashboard-staging` (or value from `ecs_cluster_staging`) exists
- [ ] **ECS Service**: Service `api-staging` (or value from `ecs_service_staging`) exists in the cluster
- [ ] **S3 Bucket**: Bucket `team-project-dashboard-frontend-staging` (or value from `s3_bucket_frontend_staging`) exists with appropriate permissions
- [ ] **CloudFront Distribution** (optional): Distribution ID is correct if provided in variables
- [ ] **ALB Endpoint** (optional): ALB endpoint URL is correct if provided for health checks

### IAM Permissions

- [ ] **CodePipeline Role**: Has permissions to access S3, CodeBuild, CodeStar, and SNS
- [ ] **CodeBuild Role**: Has permissions for ECR, ECS, S3, CloudFront, and Terraform state bucket
- [ ] **Terraform Execution Role**: Has broad permissions for infrastructure provisioning (scoped to project tags)

### Verification Commands

Run these AWS CLI commands to verify resources:

```bash
# Check S3 bucket
aws s3 ls s3://lerdi-devops-project-state

# Check DynamoDB table
aws dynamodb describe-table --table-name terraform-state-lock

# Check CodeStar connection
aws codestar-connections get-connection --connection-arn <YOUR_CONNECTION_ARN>

# Check ECR repositories
aws ecr describe-repositories --repository-names team-project-dashboard-api

# Check ECS cluster
aws ecs describe-clusters --clusters team-project-dashboard-staging

# Check ECS service
aws ecs describe-services --cluster team-project-dashboard-staging --services api-staging

# Check S3 bucket for frontend
aws s3 ls s3://team-project-dashboard-frontend-staging
```

### First-Time Setup

If this is the first time setting up pipelines:

1. **Deploy CI/CD Infrastructure First**: Apply the Terraform configuration in `ops/cicd/` to create pipelines
2. **Verify Pipeline Creation**: Check AWS Console to confirm all three pipelines are created
3. **terraform.tfvars**: Already committed to repository - no additional configuration needed
4. **Trigger Infrastructure Pipeline**: Start with the infrastructure pipeline to provision application resources
5. **Trigger Application Pipelines**: Once infrastructure is ready, trigger frontend and backend pipelines

## Notes

- Terraform infrastructure code is expected to exist in `ops/iac/`
- State files are stored in S3 bucket configured via `terraform_backend_bucket` variable
- DynamoDB table configured via `terraform_backend_dynamodb_table` variable is used for state locking
- All resources are tagged with project name (from `project_tag_name` variable) and "ManagedBy: Terraform"
- No hardcoded values - all configuration is via variables in `terraform.tfvars`
- **Backend state key**: All buildspecs use `key=iac/terraform.tfstate` to match `backend-config.hcl`

