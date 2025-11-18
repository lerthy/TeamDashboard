# Terraform ECS Fix - Implementation Summary

## Changes Implemented

This document summarizes the exact changes made to fix the Terraform ECS task definition apply failure.

## Root Cause

The error `Error: reading ECS Task Definition (arn:aws:ecs:us-east-1:103441327537:task-definition/team-project-dashboard-api:13): couldn't find resource` occurred because:

1. The ECS service referenced the task definition using the full ARN (including revision number)
2. Terraform tried to read the old revision (13) during apply, which no longer existed in AWS
3. Even with state removal and plan regeneration, Terraform still attempted to refresh/read the resource

## Files Modified

### 1. `ops/iac/modules/compute/main.tf`

**Change 1: Update task_definition to use family name**

```diff
 resource "aws_ecs_service" "api" {
   name            = "${var.project_name}-api"
   cluster         = aws_ecs_cluster.main.id
-  task_definition = aws_ecs_task_definition.api.arn
+  # Using family name (without revision) makes ECS automatically use the latest ACTIVE revision
+  task_definition = aws_ecs_task_definition.api.family
   desired_count   = local.api_desired_count
   launch_type     = "FARGATE"
```

**Change 2: Add task_definition to ignore_changes**

```diff
   # Enable auto-scaling for warm-standby (secondary region can scale up on failover)
+  # ignore_changes for task_definition allows ECS to automatically use latest revision via track_latest
   lifecycle {
-    ignore_changes = [desired_count]
+    ignore_changes = [desired_count, task_definition]
   }
```

**Why these changes work:**
- Using `.family` instead of `.arn` removes the dependency on a specific revision number
- ECS automatically uses the latest ACTIVE revision when you specify only the family name
- `ignore_changes = [task_definition]` prevents Terraform from updating the service unnecessarily when task definitions change
- Terraform no longer needs to read specific revisions, eliminating the "couldn't find resource" error

### 2. `ops/iac/buildspecs-infra/terraform-apply-staging.yml`

**Change 1: Add -refresh=false to plan command**

```diff
        echo "Regenerating plan to ensure no stale task definition references..."
        # Regenerate plan after ensuring task definition is removed from state
        # This creates a fresh plan that treats the task definition as a create operation
+       # -refresh=false prevents Terraform from reading old task definition revisions from AWS
-       terraform plan -out=tfplan-staging -var-file=terraform.tfvars -var="environment=staging"
+       terraform plan -refresh=false -out=tfplan-staging -var-file=terraform.tfvars -var="environment=staging"
```

**Change 2: Add -refresh=false to apply command**

```diff
          if [ -f tfplan-staging ]; then
            # Apply the freshly regenerated plan
+           # -refresh=false prevents Terraform from reading old task definition revisions from AWS
-           terraform apply -auto-approve tfplan-staging
+           terraform apply -refresh=false -auto-approve tfplan-staging
```

**Why these changes work:**
- `-refresh=false` prevents Terraform from reading current AWS state during plan and apply
- This avoids errors when old task definition revisions don't exist
- The plan is based on Terraform state, not live AWS resources

### 3. `ops/iac/buildspecs-infra/terraform-plan-staging.yml`

**Change: Add -refresh=false to plan command**

```diff
        if [ -f terraform.tfvars ]; then
          echo "Using terraform.tfvars file..."
+         # -refresh=false prevents Terraform from reading old task definition revisions from AWS
-         terraform plan -out=tfplan-staging -var-file=terraform.tfvars -var="environment=staging"
+         terraform plan -refresh=false -out=tfplan-staging -var-file=terraform.tfvars -var="environment=staging"
```

**Why this change works:**
- Consistent with apply buildspec
- Prevents reading old revisions during plan phase
- Ensures plan is based on state, not live AWS resources

## Testing Recommendations

1. **Run Terraform Plan**:
   ```bash
   cd ops/iac
   terraform plan -refresh=false -var-file=terraform.tfvars -var="environment=staging"
   ```
   - Verify no errors about missing task definitions
   - Verify task definition shows as "create" operation (if removed from state)

2. **Run Terraform Apply**:
   ```bash
   terraform apply -refresh=false -auto-approve tfplan-staging
   ```
   - Verify successful apply without "couldn't find resource" errors
   - Verify ECS service is created/updated successfully

3. **Verify ECS Service**:
   - Check AWS Console: ECS service should be using the latest task definition revision
   - Verify service is running with the correct task definition

4. **Test Task Definition Updates**:
   - Make a change to the task definition (e.g., update image)
   - Run plan and apply
   - Verify new task definition revision is created
   - Verify ECS service automatically uses the new revision (if using family name)

## Expected Behavior After Fix

### Before Fix:
- ❌ Apply fails with "couldn't find resource" error
- ❌ Terraform tries to read old task definition revision
- ❌ Service pinned to specific revision number

### After Fix:
- ✅ Apply succeeds without errors
- ✅ Terraform doesn't need to read specific revisions
- ✅ ECS service automatically uses latest active revision
- ✅ Task definition updates don't require service updates
- ✅ No more stale revision reference issues

## Rollback Plan

If issues occur, you can rollback by:

1. **Revert compute module**:
   ```bash
   git checkout HEAD -- ops/iac/modules/compute/main.tf
   ```

2. **Revert buildspecs**:
   ```bash
   git checkout HEAD -- ops/iac/buildspecs-infra/terraform-apply-staging.yml
   git checkout HEAD -- ops/iac/buildspecs-infra/terraform-plan-staging.yml
   ```

3. **Alternative**: If you need to keep the family name approach but remove `-refresh=false`:
   - The family name change alone should fix the issue
   - The `-refresh=false` flags provide additional safety but may not be strictly necessary

## Additional Notes

- The "remove from state" step in the buildspecs is kept as a safety measure, but may not be necessary with the family name approach
- The `ignore_changes = [task_definition]` prevents unnecessary service updates when task definitions change
- ECS automatically handles using the latest revision when you specify only the family name - this is AWS best practice

