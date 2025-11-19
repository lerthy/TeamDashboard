# Infrastructure as Code (IaC)

This directory contains Terraform configurations for provisioning the AWS infrastructure for the Team Project Dashboard application.

## Architecture

The infrastructure follows a multi-region, active-passive architecture:
- **Primary Region**: `us-east-1`
- **Standby Region**: `eu-north-1`

Key components:
- VPC with public and private subnets across multiple availability zones
- Application Load Balancer (ALB) in public subnets
- ECS Fargate, RDS, and ElastiCache in private subnets
- NAT Gateways for private subnet internet access
- Internet Gateway for public subnet internet access

## Directory Structure//

```
iac/
├── backend.tf                    # Remote state backend configuration
├── main.tf                       # Main infrastructure configuration
├── variables.tf                  # Variable definitions
├── terraform.tfvars              # Variable values (committed - verified no sensitive data)
├── terraform.tfvars.example      # Example variable values
├── backend-config.hcl.example    # Example backend configuration
├── .gitignore                    # Git ignore rules
├── README.md                     # This file
└── modules/
    └── network/
        ├── main.tf               # Network resources (VPC, subnets gateways)
        ├── variables.tf          # Network module variables
        └── outputs.tf            # Network module outputs
```

## Prerequisites

1. **AWS CLI** configured with appropriate credentials
2. **Terraform** >= 1.0 installed
3. **S3 bucket** for Terraform state storage (in primary region)
4. **DynamoDB table** for Terraform state locking

## Setup

### 0. Create DynamoDB State Lock Table

The DynamoDB table for state locking must be created before initializing Terraform. This table is not managed by this Terraform configuration to avoid circular dependencies.

**Option 1: Create via AWS CLI**

```bash
aws dynamodb create-table \
  --table-name terraform-state-lock \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region us-east-1
```

**Option 2: Create via AWS Console**

1. Navigate to DynamoDB in the AWS Console
2. Click "Create table"
3. Table name: `terraform-state-lock`
4. Partition key: `LockID` (String)
5. Settings: Use default settings or choose "On-demand" billing mode
6. Click "Create table"

**Option 3: Create via separate Terraform bootstrap script**

Create a simple bootstrap script (`bootstrap-state.tf`):

```hcl
resource "aws_dynamodb_table" "terraform_state_lock" {
  name           = "terraform-state-lock"
  billing_mode   = "PAY_PER_REQUEST"
  hash_key       = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }

  tags = {
    Name      = "Terraform State Lock Table"
    ManagedBy = "Terraform"
  }
}
```

Then run:
```bash
terraform init
terraform apply
```

**Important Notes:**
- The table must exist before running `terraform init` with the backend configuration
- The table name should match the value in your `backend-config.hcl` or `-backend-config` flags
- The table must have a partition key named `LockID` of type String
- Use the same region as your S3 state bucket

### 1. Configure Backend

The Terraform backend uses S3 for state storage and DynamoDB for state locking. Configure the backend by creating a `backend-config.hcl` file:

```hcl
bucket         = "your-terraform-state-bucket"
key            = "iac/terraform.tfstate"
region         = "us-east-1"
dynamodb_table = "terraform-state-lock"
encrypt        = true
```

Or use the example file:
```bash
cp backend-config.hcl.example backend-config.hcl
# Edit backend-config.hcl with your values
```

### 2. Configure Variables

Copy the example variables file and update with your values:

```bash
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your actual values
```

### 3. Initialize Terraform

Initialize Terraform with the backend configuration:

```bash
terraform init -backend-config=backend-config.hcl
```

Or if using command-line flags:

```bash
terraform init \
  -backend-config="bucket=your-terraform-state-bucket" \
  -backend-config="key=iac/terraform.tfstate" \
  -backend-config="region=us-east-1" \
  -backend-config="dynamodb_table=terraform-state-lock"
```

### 4. Review and Apply

Review the planned changes:

```bash
terraform plan
```

Apply the infrastructure:

```bash
terraform apply
```

## Network Module

The network module creates:
- **VPC** with configurable CIDR block
- **Public Subnets** (at least 2 in different AZs) for ALB and NAT Gateways
- **Private Subnets** (at least 2 in different AZs) for ECS, RDS, and ElastiCache
- **Internet Gateway** for public subnet internet access
- **NAT Gateways** (one per public subnet) for private subnet outbound access
- **Route Tables** and associations for public and private subnets

### Module Outputs

- `vpc_id` - VPC ID
- `public_subnet_ids` - List of public subnet IDs
- `private_subnet_ids` - List of private subnet IDs
- `nat_gateway_ids` - List of NAT Gateway IDs
- `internet_gateway_id` - Internet Gateway ID
- `public_route_table_id` - Public route table ID
- `private_route_table_ids` - List of private route table IDs

## Multi-Region Deployment

To deploy to multiple regions:

1. Use different state file keys per region:
   - Primary: `iac/us-east-1/terraform.tfstate`
   - Standby: `iac/eu-north-1/terraform.tfstate`

2. Update `terraform.tfvars` with region-specific values (AZs, CIDR blocks)

3. Initialize and apply for each region separately

## Validation

Format and validate the configuration:

```bash
terraform fmt -recursive
terraform validate
```

## Security Notes

- **terraform.tfvars** is committed to version control (verified to contain no sensitive data - actual credentials are stored in AWS Secrets Manager)
- **Never commit** `backend-config.hcl` to version control (contains backend configuration)
- Use AWS Secrets Manager for sensitive configuration
- Ensure S3 bucket versioning and encryption are enabled
- Use least-privilege IAM policies for Terraform execution

## Troubleshooting

### Backend Initialization Issues

If you encounter backend initialization errors:
1. Ensure the S3 bucket exists and is in the correct region
2. Verify DynamoDB table exists with the correct name and schema (see "Create DynamoDB State Lock Table" section above)
3. Check IAM permissions for S3 and DynamoDB access
4. Verify the DynamoDB table has the correct partition key: `LockID` (String type)

### Module Not Found

If Terraform can't find the network module:
```bash
terraform init
```

### Validation Errors

Run `terraform fmt` to fix formatting issues:
```bash
terraform fmt -recursive
```

## Next Steps

After the network infrastructure is provisioned, you can add:
- Application Load Balancer (ALB) in public subnets
- ECS Fargate cluster and services in private subnets
- RDS database in private subnets
- ElastiCache (Redis) in private subnets
- Security groups and IAM roles
- CloudWatch logging and monitoring

