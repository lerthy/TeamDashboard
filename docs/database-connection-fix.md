# Database Connection Fix - DATABASE_URL Error

## Problem

The application shows an error:
```
Invalid `prisma.user.findUnique()` invocation: error: Environment variable not found: DATABASE_URL
```

This happens because Prisma validates the schema when `PrismaClient` is imported, but `DATABASE_URL` isn't set yet.

## Root Cause

1. **Prisma Schema Validation**: Prisma's `schema.prisma` file requires `DATABASE_URL` to be available when the schema is validated
2. **Runtime Construction**: The `DATABASE_URL` was being constructed in `database.js` from individual components (DB_HOST, DB_PORT, etc.), but Prisma validates the schema when the module is imported
3. **Timing Issue**: In ES modules, imports are hoisted, so the PrismaClient import happens before the DATABASE_URL construction code runs

## Fix Applied

### 1. Updated `packages/api/src/config/database.js`

- Added better error handling and logging
- Ensured DATABASE_URL is constructed before PrismaClient is instantiated
- Added explicit error message if database configuration is missing

**Key Changes**:
- Construct `DATABASE_URL` from components (DB_HOST, DB_PORT, DB_NAME, DB_USERNAME, DB_PASSWORD) if not provided
- Throw clear error if required components are missing
- Log when DATABASE_URL is successfully constructed

## Verification Steps

### 1. Check ECS Task Definition Environment Variables

The ECS task definition should have these environment variables set:
- `DB_HOST` - RDS endpoint
- `DB_PORT` - Database port (5432 for PostgreSQL)
- `DB_NAME` - Database name
- `DB_USERNAME` - From Secrets Manager
- `DB_PASSWORD` - From Secrets Manager

### 2. Verify Secrets Manager Configuration

Check that the secrets are stored correctly in AWS Secrets Manager:

**For DB_USERNAME secret**:
- Secret ARN should be passed to `var.db_username_secret_arn`
- Secret should be JSON format: `{"username": "your_username"}` OR plain string
- ECS task definition references it as: `${secret_arn}:username::`

**For DB_PASSWORD secret**:
- Secret ARN should be passed to `var.db_password_secret_arn`
- Secret should be JSON format: `{"password": "your_password"}` OR plain string
- ECS task definition references it as: `${secret_arn}:password::`

### 3. Check IAM Permissions

The ECS task execution role needs permission to read secrets:
- `secretsmanager:GetSecretValue`
- `secretsmanager:DescribeSecret`

This is configured in `ops/iac/modules/compute/main.tf` in the `aws_iam_role_policy.ecs_task_execution_secrets` resource.

### 4. Check CloudWatch Logs

After deploying, check CloudWatch logs for:
- `"DATABASE_URL constructed from components"` - Success message
- `"Missing database configuration: {...}"` - Error showing which variables are missing

## Testing

### Local Testing

1. Set environment variables:
```bash
export DB_HOST=your-rds-endpoint.region.rds.amazonaws.com
export DB_PORT=5432
export DB_NAME=your_database_name
export DB_USERNAME=your_username
export DB_PASSWORD=your_password
```

2. Run the API:
```bash
cd packages/api
npm start
```

3. Check logs for "DATABASE_URL constructed from components"

### ECS Testing

1. Deploy the updated code
2. Check ECS task logs in CloudWatch
3. Verify the task is running (not crashing)
4. Test the signup endpoint

## Troubleshooting

### If DATABASE_URL is still not set:

1. **Check ECS Task Definition**:
   - Go to ECS Console → Task Definitions
   - Verify environment variables are set correctly
   - Verify secrets are configured correctly

2. **Check Secrets Manager**:
   - Verify secrets exist and have correct format
   - Verify secret ARNs match what's in Terraform

3. **Check IAM Permissions**:
   - Verify ECS task execution role has Secrets Manager permissions
   - Check CloudWatch logs for permission errors

4. **Check Security Groups**:
   - Verify ECS tasks can reach RDS (security group rules)
   - Verify RDS is in private subnets and accessible from ECS subnets

### If secrets format is wrong:

If your secrets are stored as plain strings (not JSON), you need to update the ECS task definition secret references:

**Current format** (for JSON secrets):
```
${secret_arn}:username::
${secret_arn}:password::
```

**For plain string secrets**, use:
```
${secret_arn}
```

But then you'd need separate secrets for username and password, or construct DATABASE_URL differently.

## Next Steps

1. **Rebuild and redeploy the API**:
   - The code changes need to be built into a new Docker image
   - Push to ECR
   - Update ECS service to use new image

2. **Verify deployment**:
   - Check ECS service is running
   - Check CloudWatch logs
   - Test the signup endpoint

3. **Monitor**:
   - Watch for any database connection errors
   - Verify data is being saved to RDS

## Additional Notes

- The fix ensures `DATABASE_URL` is constructed before Prisma validates the schema
- The error handling will now show exactly which environment variables are missing
- This approach works with both direct `DATABASE_URL` and component-based configuration

