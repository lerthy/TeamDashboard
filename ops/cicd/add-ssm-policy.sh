#!/bin/bash
# Script to add SSM Parameter Store permissions to Terraform execution role
# This avoids the 10KB IAM policy limit by creating a separate managed policy

set -e

PROJECT_NAME="team-project-dashboard"
ROLE_NAME="${PROJECT_NAME}-terraform-execution-role"
POLICY_NAME="${PROJECT_NAME}-terraform-ssm-parameter-store-policy"

echo "Creating managed policy for SSM Parameter Store access..."
echo "Role: ${ROLE_NAME}"
echo "Policy: ${POLICY_NAME}"
echo ""

# Create the policy document
cat > /tmp/ssm-policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "SSMParameterStoreRead",
      "Effect": "Allow",
      "Action": [
        "ssm:GetParameter",
        "ssm:GetParameters",
        "ssm:GetParametersByPath",
        "ssm:DescribeParameters"
      ],
      "Resource": "arn:aws:ssm:*:*:parameter/team-project-dashboard/*"
    },
    {
      "Sid": "KMSDecryptForSSM",
      "Effect": "Allow",
      "Action": [
        "kms:Decrypt"
      ],
      "Resource": "*",
      "Condition": {
        "StringEquals": {
          "kms:ViaService": "ssm.*.amazonaws.com"
        }
      }
    }
  ]
}
EOF

# Create the managed policy
echo "Creating managed policy..."
aws iam create-policy \
  --policy-name "${POLICY_NAME}" \
  --policy-document file:///tmp/ssm-policy.json \
  --description "Allows Terraform execution role to read SSM Parameter Store values for team-project-dashboard" \
  2>/dev/null || echo "Policy may already exist, continuing..."

# Get the policy ARN (account ID is needed)
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
POLICY_ARN="arn:aws:iam::${ACCOUNT_ID}:policy/${POLICY_NAME}"

echo "Policy ARN: ${POLICY_ARN}"
echo ""

# Attach the policy to the role
echo "Attaching policy to role..."
aws iam attach-role-policy \
  --role-name "${ROLE_NAME}" \
  --policy-arn "${POLICY_ARN}"

echo ""
echo "✓ Successfully added SSM Parameter Store permissions to ${ROLE_NAME}"
echo ""
echo "To verify, run:"
echo "  aws iam list-attached-role-policies --role-name ${ROLE_NAME}"
echo ""
echo "To remove later, run:"
echo "  aws iam detach-role-policy --role-name ${ROLE_NAME} --policy-arn ${POLICY_ARN}"
echo "  aws iam delete-policy --policy-arn ${POLICY_ARN}"

# Cleanup
rm -f /tmp/ssm-policy.json

