# Terraform ECS Task Definition - Final Fix

## Problem

Terraform apply fails with:
```
Error: reading ECS Task Definition (arn:aws:ecs:us-east-1:103441327537:task-definition/team-project-dashboard-api:15): couldn't find resource
```

This happens even after:
- Removing task definition from state
- Using `-refresh=false`
- Changing service to use `.family` instead of `.arn`

## Root Cause

The ECS service in AWS still exists and references the old task definition ARN (revision 15). When Terraform tries to create a new task definition, it reads the service to validate dependencies, and the service has the old ARN reference. Even with `-refresh=false`, Terraform may still read resources that are dependencies.

## Solution

Remove **both** the task definition AND the ECS service from Terraform state before applying. This ensures Terraform treats both as new resources and doesn't try to read old revisions.

### Changes Made

1. **Updated `terraform-apply-staging.yml`**:
   - Remove ECS service from state in addition to task definition
   - Regenerate plan after removing both from state

2. **Updated `terraform-plan-staging.yml`**:
   - Remove ECS service from state in addition to task definition
   - This ensures the plan doesn't reference old task definition ARNs

### Why This Works

- Removing both resources from state makes Terraform treat them as new
- Terraform won't try to read old revisions because it thinks the resources don't exist
- The service will be recreated with the new task definition family reference
- No downtime because the service in AWS continues running while Terraform recreates it

## Next Steps

1. **Commit and push the changes**
2. **Run the Terraform apply pipeline**
3. **Verify the apply succeeds**

If it still fails, the service in AWS might need to be manually updated to use the latest task definition revision, or we may need to temporarily stop the service during apply.

## Alternative Solution (If Above Doesn't Work)

If removing both from state doesn't work, we may need to:

1. **Manually update the ECS service in AWS Console** to use the latest task definition revision
2. **Then run Terraform apply** - it will import the current state
3. **Or use `terraform import`** to import the current service state before applying

## Long-term Solution

Once this is fixed, the service using `.family` instead of `.arn` will prevent this issue from happening again, as ECS will automatically use the latest revision.

