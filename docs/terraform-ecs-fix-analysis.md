# Terraform ECS Task Definition Apply Failure - Root Cause Analysis & Fix

## Executive Summary

**Error**: `Error: reading ECS Task Definition (arn:aws:ecs:us-east-1:103441327537:task-definition/team-project-dashboard-api:13): couldn't find resource`

**Root Cause**: The ECS service references the task definition using the full ARN (including revision number). When Terraform applies, it attempts to read the current state of the task definition resource to validate the plan. Even after removing the resource from state and regenerating the plan, Terraform's apply phase still tries to refresh/read the old revision (13) which no longer exists in AWS.

## Detailed Root Cause Analysis

### 1. Why Terraform Tries to Read `team-project-dashboard-api:13` During Creation

**Primary Issue**: The ECS service at line 297 of `modules/compute/main.tf` uses:
```hcl
task_definition = aws_ecs_task_definition.api.arn
```

This ARN includes the revision number (e.g., `:13`, `:14`). When Terraform applies:

1. **State Refresh Phase**: Even with a plan file, Terraform may attempt to refresh resource state to validate the plan matches current infrastructure
2. **Resource Validation**: Terraform reads the task definition resource to ensure it exists and matches the plan
3. **Stale Revision Reference**: If the old revision (13) was deleted from AWS but the plan or state still references it, Terraform fails

**Why `-refresh=false` Doesn't Fully Help**: 
- The log shows the buildspec was using `-replace` and `-refresh=false`, but the error still occurred
- Terraform may still attempt to read the resource during the apply phase for validation, even with `-refresh=false`
- The ARN reference forces Terraform to know the exact revision, which creates a dependency on that revision existing

### 2. Module Configuration Issues

**Problem in `modules/compute/main.tf`**:

1. **Line 297**: `task_definition = aws_ecs_task_definition.api.arn`
   - Uses full ARN with revision number
   - Creates tight coupling to specific revision
   - Forces Terraform to validate that revision exists

2. **Missing `track_latest`**: The ECS service doesn't use `track_latest = true`, which is AWS best practice for ECS services
   - Without `track_latest`, the service is pinned to a specific revision
   - With `track_latest`, the service automatically uses the latest revision of the task definition family

3. **Lifecycle Configuration**: The service only ignores `desired_count` changes, not `task_definition` changes
   - This means every task definition update triggers a service update
   - Should use `ignore_changes = [task_definition]` OR use `track_latest = true`

### 3. Buildspec Workflow Issues

**Current Flow** (from `terraform-apply-staging.yml`):
1. Copy plan file from previous stage
2. Remove task definition from state
3. Regenerate plan
4. Apply plan

**Problems**:
1. **Plan Regeneration Without Refresh**: The plan regeneration at line 35 doesn't use `-refresh=false`, so it may still try to read old state
2. **No Refresh Suppression on Apply**: Line 40 applies without `-refresh=false`, allowing Terraform to refresh state
3. **Stale Plan Artifact**: The copied plan file (lines 16-23) is immediately discarded, making the copy step unnecessary

**Why the "Remove from State + Regenerate Plan" Flow Fails**:
- Even after removing from state, if Terraform tries to refresh during plan or apply, it may attempt to read the resource from AWS
- The ARN reference in the service forces Terraform to resolve the exact revision
- If that revision doesn't exist, the read fails

### 4. AWS ECS Eventually-Consistent APIs

**Potential Contributing Factor**:
- ECS APIs are eventually consistent
- Task definition revisions may take time to propagate
- However, the error suggests the revision simply doesn't exist (was deleted), not a propagation delay

## Concrete Problems Identified

### Problem 1: ECS Service Uses ARN Instead of Family
**Location**: `modules/compute/main.tf:297`
```hcl
task_definition = aws_ecs_task_definition.api.arn  # ❌ BAD: Pins to specific revision
```

**Should be**:
```hcl
task_definition = aws_ecs_task_definition.api.family  # ✅ GOOD: Uses family (ECS auto-uses latest revision)
```

### Problem 2: Missing Lifecycle Configuration
**Location**: `modules/compute/main.tf:324-326`
```hcl
lifecycle {
  ignore_changes = [desired_count]  # ❌ Missing task_definition
}
```

**Should include**:
```hcl
lifecycle {
  ignore_changes = [desired_count, task_definition]  # ✅ Prevents service update on every task def change
}
```

### Problem 3: Buildspec Plan Regeneration Doesn't Suppress Refresh
**Location**: `terraform-apply-staging.yml:35`
```bash
terraform plan -out=tfplan-staging ...  # ❌ No -refresh=false
```

**Should be**:
```bash
terraform plan -refresh=false -out=tfplan-staging ...  # ✅ Prevents reading old state
```

### Problem 4: Apply Doesn't Suppress Refresh
**Location**: `terraform-apply-staging.yml:40`
```bash
terraform apply -auto-approve tfplan-staging  # ❌ No -refresh=false
```

**Should be**:
```bash
terraform apply -refresh=false -auto-approve tfplan-staging  # ✅ Prevents reading old state
```

## Recommended Fixes

### Fix 1: Update ECS Service to Use Family Name (RECOMMENDED)

**File**: `ops/iac/modules/compute/main.tf`

**Change**:
```diff
resource "aws_ecs_service" "api" {
  name            = "${var.project_name}-api"
  cluster         = aws_ecs_cluster.main.id
- task_definition = aws_ecs_task_definition.api.arn
+ task_definition = aws_ecs_task_definition.api.family
  desired_count   = local.api_desired_count
  launch_type     = "FARGATE"

  network_configuration {
    ...
  }

  lifecycle {
-   ignore_changes = [desired_count]
+   ignore_changes = [desired_count, task_definition]
  }
}
```

**Why This Works**:
- Using `.family` instead of `.arn` avoids pinning to a specific revision number
- When you use the family name (without revision), ECS automatically uses the latest ACTIVE revision of that family
- `ignore_changes = [task_definition]` prevents Terraform from updating the service when the task definition resource changes, since ECS already handles using the latest revision automatically
- This eliminates the "couldn't find resource" error because Terraform no longer needs to read a specific revision

### Fix 2: Update Buildspec to Suppress Refresh

**File**: `ops/iac/buildspecs-infra/terraform-apply-staging.yml`

**Change**:
```diff
      - |
        echo "Regenerating plan to ensure no stale task definition references..."
        # Regenerate plan after ensuring task definition is removed from state
        # This creates a fresh plan that treats the task definition as a create operation
-       terraform plan -out=tfplan-staging -var-file=terraform.tfvars -var="environment=staging"
+       terraform plan -refresh=false -out=tfplan-staging -var-file=terraform.tfvars -var="environment=staging"
      - |
        if [ -f terraform.tfvars ]; then
          if [ -f tfplan-staging ]; then
            # Apply the freshly regenerated plan
-           terraform apply -auto-approve tfplan-staging
+           terraform apply -refresh=false -auto-approve tfplan-staging
          else
```

**Why This Works**:
- `-refresh=false` prevents Terraform from reading current AWS state during plan and apply
- This avoids the "couldn't find resource" error when old revisions don't exist
- The plan is based on state, not live AWS resources

### Fix 3: Simplify Buildspec (Remove Unnecessary Plan Copy)

**File**: `ops/iac/buildspecs-infra/terraform-apply-staging.yml`

**Change**: Remove lines 15-23 (the plan file copy step) since we always regenerate the plan anyway.

### Alternative Fix: Use ARN with Proper Lifecycle (If track_latest Not Available)

If `track_latest` is not available in your Terraform AWS provider version, use:

```hcl
resource "aws_ecs_service" "api" {
  ...
  task_definition = aws_ecs_task_definition.api.arn
  
  lifecycle {
    ignore_changes = [desired_count, task_definition]
    # This allows Terraform to create new task definitions without updating the service
    # The service will continue using its current task definition
    # You'll need to manually update the service or use a separate mechanism
  }
}
```

**Note**: This is less ideal than `track_latest` because it requires manual service updates.

## Recommended Pipeline Flow

### Option A: Plan + Apply in Separate Jobs (Current Approach - IMPROVED)

**Plan Job** (`terraform-plan-staging.yml`):
1. Remove task definition from state (if exists)
2. Run `terraform plan -refresh=false -out=tfplan-staging`
3. Store plan artifact

**Apply Job** (`terraform-apply-staging.yml`):
1. Copy plan artifact
2. Remove task definition from state (if exists) - safety check
3. Run `terraform apply -refresh=false -auto-approve tfplan-staging`

**Pros**: 
- Plan can be reviewed before apply
- Plan artifact can be stored for audit

**Cons**:
- Two separate jobs
- State may change between plan and apply

### Option B: Plan + Apply in Single Job (SIMPLER)

**Single Job**:
1. Remove task definition from state (if exists)
2. Run `terraform plan -refresh=false -out=tfplan-staging`
3. Run `terraform apply -refresh=false -auto-approve tfplan-staging`

**Pros**:
- Simpler workflow
- No state drift between plan and apply
- No artifact management needed

**Cons**:
- No plan review step
- Can't store plan for audit

## Implementation Steps

1. **Update ECS Service Configuration** (Fix 1)
   - Change `task_definition` from `.arn` to `.family`
   - Add `track_latest = true`
   - Update `lifecycle.ignore_changes` to include `task_definition`

2. **Update Buildspec** (Fix 2)
   - Add `-refresh=false` to plan command
   - Add `-refresh=false` to apply command
   - Optionally remove plan copy step (Fix 3)

3. **Test the Fix**
   - Run plan job and verify no errors
   - Run apply job and verify successful apply
   - Verify ECS service uses latest task definition revision

4. **Monitor**
   - Check that task definition updates don't cause apply failures
   - Verify service automatically uses new revisions

## Expected Outcome

After implementing these fixes:
- ✅ Terraform apply will succeed without "couldn't find resource" errors
- ✅ ECS service will automatically use latest task definition revision
- ✅ Task definition updates won't require service updates
- ✅ No more stale revision reference issues
- ✅ Cleaner, more maintainable Terraform code

## Additional Notes

- **Provider Version**: AWS provider `~> 5.0` (already in use) supports all required features
- **State Management**: The "remove from state" approach is a workaround. With proper configuration (Fix 1), this may not be necessary, but keeping it provides additional safety
- **Best Practice**: Using the family name (without revision) is AWS-recommended for ECS services that should always use the latest active task definition revision
- **Note**: There is no `track_latest` attribute in Terraform's `aws_ecs_service` resource. ECS automatically uses the latest active revision when you specify only the family name

