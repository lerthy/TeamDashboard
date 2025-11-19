#!/bin/bash
# Script to check backend ECS service and ALB target group status

set -e

PROJECT_NAME="team-project-dashboard"
ENVIRONMENT="staging"
REGION="us-east-1"

echo "=========================================="
echo "Checking Backend Status"
echo "=========================================="
echo ""

# Get cluster name
CLUSTER_NAME="${PROJECT_NAME}-${ENVIRONMENT}-cluster"
echo "Cluster: $CLUSTER_NAME"
echo ""

# Check ECS service status
echo "--- ECS Service Status ---"
SERVICE_NAME="${PROJECT_NAME}-${ENVIRONMENT}-api-service"
aws ecs describe-services \
  --cluster "$CLUSTER_NAME" \
  --services "$SERVICE_NAME" \
  --region "$REGION" \
  --query 'services[0].{Status:status,Running:runningCount,Desired:desiredCount,Deployments:deployments[*].{Status:status,Running:runningCount,Desired:desiredCount}}' \
  --output table

echo ""
echo "--- ECS Tasks Status ---"
TASK_ARNS=$(aws ecs list-tasks \
  --cluster "$CLUSTER_NAME" \
  --service-name "$SERVICE_NAME" \
  --region "$REGION" \
  --query 'taskArns[]' \
  --output text)

if [ -z "$TASK_ARNS" ]; then
  echo "No tasks found!"
else
  for TASK_ARN in $TASK_ARNS; do
    echo "Task: $TASK_ARN"
    aws ecs describe-tasks \
      --cluster "$CLUSTER_NAME" \
      --tasks "$TASK_ARN" \
      --region "$REGION" \
      --query 'tasks[0].{LastStatus:lastStatus,DesiredStatus:desiredStatus,HealthStatus:healthStatus,StoppedReason:stoppedReason}' \
      --output table
    echo ""
  done
fi

echo ""
echo "--- CloudWatch Logs (Last 20 lines) ---"
LOG_GROUP="/ecs/${PROJECT_NAME}-${ENVIRONMENT}-api"
if aws logs describe-log-groups --log-group-name-prefix "$LOG_GROUP" --region "$REGION" --query 'logGroups[0].logGroupName' --output text 2>/dev/null | grep -q "$LOG_GROUP"; then
  LOG_STREAM=$(aws logs describe-log-streams \
    --log-group-name "$LOG_GROUP" \
    --region "$REGION" \
    --order-by LastEventTime \
    --descending \
    --max-items 1 \
    --query 'logStreams[0].logStreamName' \
    --output text)
  
  if [ "$LOG_STREAM" != "None" ] && [ -n "$LOG_STREAM" ]; then
    echo "Latest log stream: $LOG_STREAM"
    aws logs get-log-events \
      --log-group-name "$LOG_GROUP" \
      --log-stream-name "$LOG_STREAM" \
      --region "$REGION" \
      --limit 20 \
      --query 'events[*].message' \
      --output text | tail -20
  else
    echo "No log streams found"
  fi
else
  echo "Log group not found: $LOG_GROUP"
fi

echo ""
echo "--- ALB Target Group Health ---"
TARGET_GROUP_NAME="tpd-${ENVIRONMENT}-api-tg"
TARGET_GROUP_ARN=$(aws elbv2 describe-target-groups \
  --names "$TARGET_GROUP_NAME" \
  --region "$REGION" \
  --query 'TargetGroups[0].TargetGroupArn' \
  --output text)

if [ "$TARGET_GROUP_ARN" != "None" ] && [ -n "$TARGET_GROUP_ARN" ]; then
  echo "Target Group: $TARGET_GROUP_NAME"
  aws elbv2 describe-target-health \
    --target-group-arn "$TARGET_GROUP_ARN" \
    --region "$REGION" \
    --query 'TargetHealthDescriptions[*].{Target:Target.Id,Port:Target.Port,Health:TargetHealth.State,Reason:TargetHealth.Reason,Description:TargetHealth.Description}' \
    --output table
else
  echo "Target group not found: $TARGET_GROUP_NAME"
fi

echo ""
echo "=========================================="
echo "Done"
echo "=========================================="

