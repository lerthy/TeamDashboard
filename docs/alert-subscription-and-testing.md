# Alert Subscription and Testing Guide

This document provides step-by-step instructions for subscribing to CloudWatch alarm notifications via email and testing the alert system.

## Table of Contents

1. [Overview](#overview)
2. [Subscribing to Email Alerts](#subscribing-to-email-alerts)
3. [Confirming Email Subscription](#confirming-email-subscription)
4. [Verifying Subscription Status](#verifying-subscription-status)
5. [Testing Alarms](#testing-alarms)
6. [Troubleshooting](#troubleshooting)

---

## Overview

The infrastructure includes CloudWatch alarms that monitor:
- **High 5xx Error Rate**: >5% of requests returning 5xx errors for 5 minutes
- **High Latency**: Average response time >2.0 seconds
- **High CPU Usage**: ECS service CPU utilization >80%
- **High Memory Usage**: ECS service memory utilization >80%
- **RDS Alarms**: High CPU, high connections, low storage
- **ElastiCache Alarms**: High CPU, high memory, high evictions

All alarms send notifications to an SNS topic, which forwards emails to subscribed addresses.

**SNS Topic**: `team-project-dashboard-staging-alarm-notifications`

---


### Step 1: Check Your Email

After subscribing, AWS SNS sends a confirmation email to your address.

![Email for confirmation](../images/Email_for_confirmation.png)

The email will have:
- **Subject**: "AWS Notification - Subscription Confirmation"
- **From**: `no-reply@sns.amazonaws.com` or similar AWS email address
- **Content**: A confirmation link



### Step 2: Click the Confirmation Link

1. Open the confirmation email
2. Click the **Confirm subscription** link in the email
3. You'll be redirected to an AWS page confirming your subscription

**Image Placeholder**: `[../images/Subs_Confirmed.png]`

The subscription status will change from **"Pending confirmation"** to **"Confirmed"** in the AWS Console.

---



## Testing Alarms

### Test 1: Send Direct Test Message to SNS

This tests email delivery without triggering actual alarms:

```bash
aws sns publish \
  --topic-arn "arn:aws:sns:<region>:<account-id>:team-project-dashboard-<environment>-alarm-notifications" \
  --subject "Test: CloudWatch Alarm Notification" \
  --message "This is a test message to verify email notifications are working correctly. If you receive this email, your SNS subscription is confirmed and working!" \
  --region <region>
```

**Example**:
```bash
aws sns publish \
  --topic-arn "arn:aws:sns:us-east-1:103441327537:team-project-dashboard-staging-alarm-notifications" \
  --subject "Test: CloudWatch Alarm Notification" \
  --message "This is a test message to verify email notifications are working correctly." \
  --region us-east-1
```

**Expected Result**: You should receive an email with the test message within 1-2 minutes.

**Image Placeholder**: `../images/Alarm1.png`

### Test 2: Manually Trigger 5xx Error Rate Alarm

Test the high 5xx error rate alarm:

```bash
aws cloudwatch set-alarm-state \
  --alarm-name "team-project-dashboard-<environment>-alb-5xx-error-rate" \
  --state-value ALARM \
  --state-reason "Testing email notification - manual trigger" \
  --region <region>
```

**Example**:
```bash
aws cloudwatch set-alarm-state \
  --alarm-name "team-project-dashboard-staging-alb-5xx-error-rate" \
  --state-value ALARM \
  --state-reason "Testing email notification - manual trigger" \
  --region us-east-1
```

**Expected Result**: You should receive an email notification with:
- **Subject**: "ALARM: team-project-dashboard-staging-alb-5xx-error-rate"
- **Content**: Alarm details including state, reason, and metric information

**Image Placeholder**: `[../images/Alarm2.png]`


---

## Alarm Email Format

When an alarm triggers, you'll receive an email with:

**Subject**: `ALARM: "<alarm-name>" in US East (N. Virginia)`

**Content Includes**:
- Alarm name
- Current state (ALARM/OK)
- State reason
- Timestamp
- Metric details
- Threshold information
- Link to CloudWatch console

