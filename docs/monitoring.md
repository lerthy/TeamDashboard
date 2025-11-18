# Monitoring, Logging, and Alerting

This document describes the monitoring, logging, and alerting implementation for the Team Project Dashboard application.

## Overview

The infrastructure includes comprehensive monitoring through CloudWatch dashboards, alarms, and SNS notifications. All application logs are sent to CloudWatch Logs, and key metrics are collected from ALB, ECS, RDS, and ElastiCache.

## Logging

### Log Groups

All application logs are configured to send to CloudWatch Logs with environment-specific log groups:

- **ECS/Lambda Logs**: `/aws/app/<environment>`
  - Example: `/aws/app/staging` or `/aws/app/production`
  - Logs are automatically sent from ECS tasks using the `awslogs` log driver
  - Log retention is configurable via the `log_retention_days` variable

### Viewing Logs

1. Navigate to CloudWatch Logs in the AWS Console
2. Select the log group `/aws/app/<environment>`
3. View log streams from individual ECS tasks

## Metrics Collection

Metrics are collected from the following sources:

- **ALB / API Gateway**: Request counts (2xx/4xx/5xx), latency, target response time
- **ECS / Lambda**: CPU utilization, memory utilization
- **RDS / DynamoDB**: CPU utilization, database connections, read/write latency, free storage
- **Redis / ElastiCache**: CPU utilization, cache hits/misses, evictions, network I/O

## CloudWatch Dashboard

A CloudWatch Dashboard is automatically created with the name: `${project_name}-${environment}-dashboard`

### Dashboard Widgets

The dashboard includes the following widgets:

1. **ECS API Service CPU and Memory Utilization**
   - CPU utilization percentage
   - Memory utilization percentage

2. **ALB Request Metrics**
   - Total request count
   - Target response time (latency)
   - HTTP 2xx response count
   - HTTP 4xx response count
   - HTTP 5xx response count

3. **RDS Database Metrics (Connections, Latency, Throttles)**
   - CPU utilization
   - Database connections
   - Read latency (indicates throttling)
   - Write latency (indicates throttling)
   - Freeable memory
   - Free storage space

4. **ElastiCache Redis Metrics**
   - CPU utilization
   - Network bytes in/out
   - Evictions

5. **ElastiCache Cache Hit Ratio**
   - Calculated as: `(CacheHits / (CacheHits + CacheMisses)) * 100`
   - Displayed as a percentage (0-100%)

### Accessing the Dashboard

1. Navigate to CloudWatch in the AWS Console
2. Go to "Dashboards" in the left menu
3. Select the dashboard: `${project_name}-${environment}-dashboard`

## Alerting

### CloudWatch Alarms

The following alarms are configured:

1. **High 5xx Error Rate** (>5% for 5 minutes)
   - Alarm Name: `${project_name}-${environment}-alb-5xx-error-rate`
   - Monitors: Percentage of 5xx errors relative to total requests
   - Threshold: >5% for 5 minutes
   - Evaluation: 1 period of 300 seconds

2. **High Latency or CPU Usage**
   - **ALB High Response Time**: `${project_name}-${environment}-alb-high-response-time`
     - Threshold: >2.0 seconds average response time
   - **ECS High CPU**: `${project_name}-${environment}-ecs-api-cpu-high`
     - Threshold: >80% CPU utilization (configurable)
   - **ECS High Memory**: `${project_name}-${environment}-ecs-api-memory-high`
     - Threshold: >80% memory utilization (configurable)

3. **RDS Alarms**
   - High CPU utilization
   - High connection count
   - Low free storage space

4. **ElastiCache Alarms**
   - High CPU utilization
   - High memory utilization
   - High evictions

All alarms are configured to send notifications to an SNS topic when triggered.

## SNS Topic and Email Subscriptions

### SNS Topic

An SNS topic is automatically created for alarm notifications:
- Topic Name: `${project_name}-${environment}-alarm-notifications`

### Email Subscription Process

#### Initial Setup (via Terraform)

Email addresses can be configured during infrastructure deployment by setting the `sns_notification_emails` variable in `terraform.tfvars`:

```hcl
sns_notification_emails = [
  "admin@example.com",
  "ops-team@example.com"
]
```

When Terraform applies, it will:
1. Create the SNS topic
2. Create email subscriptions for each address
3. Send confirmation emails to each address

#### Manual Subscription (Post-Deployment)

If you need to add email subscriptions after deployment:

1. **Via AWS Console:**
   - Navigate to SNS in the AWS Console
   - Select the topic: `${project_name}-${environment}-alarm-notifications`
   - Click "Create subscription"
   - Choose "Email" as the protocol
   - Enter the email address
   - Click "Create subscription"
   - Check the email inbox and click the confirmation link

2. **Via AWS CLI:**
   ```bash
   aws sns subscribe \
     --topic-arn arn:aws:sns:REGION:ACCOUNT_ID:${project_name}-${environment}-alarm-notifications \
     --protocol email \
     --notification-endpoint your-email@example.com
   ```
   - Check the email inbox and click the confirmation link

3. **Via Terraform (Recommended):**
   - Add the email address to `sns_notification_emails` in `terraform.tfvars`
   - Run `terraform apply`

### Confirming Email Subscriptions

After subscribing (either automatically or manually), you must:

1. Check the email inbox for a confirmation message from AWS SNS
2. Click the confirmation link in the email
3. The subscription status will change from "Pending confirmation" to "Confirmed"

**Important**: Email subscriptions are not active until confirmed. Alarms will not send emails to unconfirmed subscriptions.

### Viewing Subscriptions

To view current subscriptions:

1. Navigate to SNS in the AWS Console
2. Select the topic: `${project_name}-${environment}-alarm-notifications`
3. Click on the "Subscriptions" tab
4. View the list of subscriptions and their status (Confirmed/Pending confirmation)

## Testing Alarms

### Testing the 5xx Error Rate Alarm

To test that the 5xx error rate alarm triggers correctly:

1. **Generate Test Errors (Development/Staging Only):**
   ```bash
   # Use a load testing tool or script to generate 5xx errors
   # Ensure >5% of requests return 5xx status codes for at least 5 minutes
   ```

2. **Manually Set Alarm State (Testing Only):**
   ```bash
   aws cloudwatch set-alarm-state \
     --alarm-name "${project_name}-${environment}-alb-5xx-error-rate" \
     --state-value ALARM \
     --state-reason "Testing alarm notification"
   ```

3. **Verify:**
   - Check CloudWatch Alarms console - alarm should be in ALARM state
   - Check email inbox for notification from SNS
   - Verify email contains alarm details

### Testing High Latency Alarm

1. **Generate High Latency (Development/Staging Only):**
   - Simulate slow database queries or high load
   - Ensure average response time exceeds 2.0 seconds for the evaluation period

2. **Manually Set Alarm State:**
   ```bash
   aws cloudwatch set-alarm-state \
     --alarm-name "${project_name}-${environment}-alb-high-response-time" \
     --state-value ALARM \
     --state-reason "Testing alarm notification"
   ```

3. **Verify:**
   - Check CloudWatch Alarms console
   - Check email inbox for notification

### Testing CPU/Memory Alarms

1. **Generate High CPU/Memory (Development/Staging Only):**
   - Run CPU-intensive tasks in the application
   - Or use stress testing tools

2. **Manually Set Alarm State:**
   ```bash
   # For CPU alarm
   aws cloudwatch set-alarm-state \
     --alarm-name "${project_name}-${environment}-ecs-api-cpu-high" \
     --state-value ALARM \
     --state-reason "Testing alarm notification"
   
   # For Memory alarm
   aws cloudwatch set-alarm-state \
     --alarm-name "${project_name}-${environment}-ecs-api-memory-high" \
     --state-value ALARM \
     --state-reason "Testing alarm notification"
   ```

3. **Verify:**
   - Check CloudWatch Alarms console
   - Check email inbox for notification

### Testing Email Notifications

To verify email notifications work without triggering actual alarms:

1. **Send Test Message to SNS Topic:**
   ```bash
   aws sns publish \
     --topic-arn arn:aws:sns:REGION:ACCOUNT_ID:${project_name}-${environment}-alarm-notifications \
     --subject "Test Alarm Notification" \
     --message "This is a test message to verify email subscriptions are working."
   ```

2. **Verify:**
   - Check all subscribed email inboxes
   - Confirm the test message was received

## Alarm Configuration

Alarm thresholds and evaluation periods can be configured via Terraform variables:

- `cpu_threshold`: CPU utilization threshold (default: 80%)
- `memory_threshold`: Memory utilization threshold (default: 80%)
- `alarm_evaluation_periods`: Number of periods to evaluate (default: 2)
- `alarm_period`: Period in seconds (default: 300 seconds = 5 minutes)

These can be adjusted in `terraform.tfvars`:

```hcl
cpu_threshold            = 85
memory_threshold         = 85
alarm_evaluation_periods = 2
alarm_period            = 300
```

## Troubleshooting

### Alarms Not Triggering

1. Check alarm state in CloudWatch Console
2. Verify metric data is being collected
3. Check alarm threshold and evaluation period settings
4. Ensure metric dimensions match your resources

### Email Notifications Not Received

1. **Check Subscription Status:**
   - Verify email subscription is "Confirmed" (not "Pending confirmation")
   - Re-send confirmation email if needed

2. **Check SNS Topic:**
   - Verify SNS topic exists and has subscriptions
   - Check topic ARN matches alarm configuration

3. **Check Alarm Actions:**
   - Verify alarm has `alarm_actions` set to SNS topic ARN
   - Check CloudWatch alarm configuration

4. **Check Email Spam Folder:**
   - AWS SNS emails may be filtered as spam
   - Add `no-reply@sns.amazonaws.com` to allowed senders

5. **Test SNS Topic Directly:**
   ```bash
   aws sns publish \
     --topic-arn <topic-arn> \
     --subject "Test" \
     --message "Test message"
   ```

### Dashboard Not Showing Data

1. Verify resources are running and generating metrics
2. Check dashboard time range (default is last 1 hour)
3. Ensure metrics have been collected for the selected time period
4. Verify dashboard JSON is valid (check CloudWatch console for errors)

## Best Practices

1. **Email Subscriptions:**
   - Use a distribution list or team email for production alerts
   - Keep subscriptions confirmed and active
   - Monitor subscription health regularly

2. **Alarm Thresholds:**
   - Set thresholds based on baseline metrics
   - Avoid setting thresholds too low (false positives)
   - Review and adjust thresholds based on actual usage patterns

3. **Testing:**
   - Test alarms in staging before production
   - Document alarm response procedures
   - Regularly verify email subscriptions are working

4. **Monitoring:**
   - Review dashboard regularly
   - Set up additional alarms for critical metrics
   - Use CloudWatch Insights for log analysis

## Additional Resources

- [CloudWatch Dashboards Documentation](https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/CloudWatch_Dashboards.html)
- [CloudWatch Alarms Documentation](https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/AlarmThatSendsEmail.html)
- [SNS Email Subscriptions](https://docs.aws.amazon.com/sns/latest/dg/sns-email-notifications.html)

