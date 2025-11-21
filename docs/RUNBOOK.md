# Team Project Dashboard - Operational Runbook

Complete operational guide for deploying, managing, and troubleshooting the Team Project Dashboard application.

---

## 1. System Overview

### 1.1 Project Description

A full-stack team project management system featuring a Node.js/Express REST API backend and React frontend. Users can create, read, update, and delete projects and tasks through an intuitive web interface backed by PostgreSQL database storage and Redis caching.

Multi-tier cloud infrastructure deployment featuring:

- **Frontend**: React web application served via S3 + CloudFront
- **Backend**: Node.js/Express REST API running on ECS Fargate
- **Database**: PostgreSQL 16 on RDS with warm standby
- **Cache**: Redis 7 on ElastiCache
- **CI/CD**: Automated deployment pipelines via AWS CodePipeline
- **Monitoring**: CloudWatch, X-Ray, WAF, and SNS alerting

### 1.2 Technology Stack

| Component | Technology | Version |
|-----------|-----------|---------|
| Infrastructure | Terraform | 1.0+ |
| Backend Runtime | Node.js | 20+ |
| Backend Framework | Express | 4.18.2 |
| Frontend Framework | React | 19.2.0 |
| Frontend Build Tool | Vite | 7.2.2 |
| Database | PostgreSQL | 16 |
| Cache | Redis | 7.0 |
| ORM | Prisma | 5.19.1 |
| Container Orchestration | AWS ECS Fargate | - |
| Load Balancer | Application Load Balancer | - |
| CDN | CloudFront | - |
| CI/CD | CodePipeline + CodeBuild | - |
| Monitoring | CloudWatch + X-Ray | - |
| Security | WAF v2 | - |

### 1.3 Service Endpoints

| Service | Endpoint | Purpose |
|---------|----------|---------|
| CloudFront | `https://<distribution-id>.cloudfront.net` | Frontend delivery + API routing |
| ALB (Primary) | `http://<alb-dns>.us-east-1.elb.amazonaws.com` | Direct backend API access |
| ALB (Standby) | `http://<alb-standby-dns>.eu-north-1.elb.amazonaws.com` | Failover backend API |
| RDS (Primary) | `<rds-endpoint>:5432` | Main database |
| RDS (Standby) | `<rds-standby-endpoint>:5432` | Standby database |
| ElastiCache (Primary) | `<redis-endpoint>:6379` | Primary cache |
| ElastiCache (Standby) | `<redis-standby-endpoint>:6379` | Standby cache |

---

## 📋 Table of Contents

- [Prerequisites](#prerequisites)
- [1. Deploy Docker Images](#1-deploy-docker-images)
- [2. Terraform Apply (Infrastructure)](#2-terraform-apply-infrastructure)
- [3. Rollback Procedures](#3-rollback-procedures)
- [4. Recovery Procedures](#4-recovery-procedures)
- [5. Scaling Procedures](#5-scaling-procedures)
- [6. Testing Alerts](#6-testing-alerts)
- [Quick Reference](#quick-reference)

---

## Prerequisites

### Required Tools

- **Docker** 20.10+ and **Docker Compose** 2.0+
- **AWS CLI** 2.0+ configured with credentials
- **Terraform** >= 1.0
- **Node.js** 20+ (for local development)

### Required Access

- AWS account with appropriate IAM permissions
- Access to AWS Console
- GitHub repository access (for CI/CD)
- Email access (for SNS notifications)

### Environment Variables

```bash
export PROJECT_NAME="team-project-dashboard"
export ENVIRONMENT="staging"
export AWS_REGION="us-east-1"
export CLUSTER_NAME="${PROJECT_NAME}-${ENVIRONMENT}-cluster"
export SERVICE_NAME="${PROJECT_NAME}-${ENVIRONMENT}-api-service"
export ECR_REPO="${PROJECT_NAME}-api"
```

---

## 1. Deploy Docker Images

### Local Development Setup

1. **Navigate to packages directory:**
   ```bash
   cd packages
   ```

2. **Create `.env` file with required variables:**
   ```env
   POSTGRES_USER=postgres
   POSTGRES_PASSWORD=postgres
   POSTGRES_DB=teamdashboard
   DATABASE_URL=postgresql://postgres:postgres@db:5432/teamdashboard
   REDIS_URL=redis://cache:6379
   JWT_SECRET=your-local-secret-key
   JWT_EXPIRES_IN=7d
   PORT=5002
   NODE_ENV=development
   CORS_ORIGIN=http://localhost:5001
   RUN_MIGRATIONS_ON_STARTUP=true
   ```

3. **Build and start all containers:**
   ```bash
   docker compose up --build
   ```

4. **Run database migrations:**
   ```bash
   docker compose exec api npx prisma migrate dev
   ```

5. **Verify services are running:**
   - Frontend: http://localhost:5001
   - Backend API: http://localhost:5002
   - Health check: http://localhost:5002/health

### View Container Status

- **Check running containers:** `docker compose ps`
- **View logs:** `docker compose logs -f [service-name]`
- **Check health:** `curl http://localhost:5002/health`

### Troubleshooting

- **Containers won't start:** Check logs with `docker compose logs`
- **Port conflicts:** Change ports in `.env` or stop conflicting services
- **Database connection issues:** Ensure database container is healthy before starting API
- **Health checks failing:** Check application logs and verify endpoints are responding

---

## 2. Terraform Apply (Infrastructure)

### Prerequisites

1. **S3 bucket for Terraform state** (must exist)
2. **DynamoDB table for state locking** (must exist, name: `terraform-state-lock`)
3. **AWS Secrets Manager secrets** (database credentials, JWT secret)

### Setup Steps

1. **Navigate to infrastructure directory:**
   ```bash
   cd ops/iac
   ```

2. **Configure backend:**
   - Copy `backend-config.hcl.example` to `backend-config.hcl`
   - Update with your S3 bucket and DynamoDB table details

3. **Configure variables:**
   - Copy `terraform.tfvars.example` to `terraform.tfvars`
   - Update with your AWS region, project name, environment, and resource configurations

4. **Create required secrets in AWS Secrets Manager:**
   - Database username: `team-project-dashboard/db/username`
   - Database password: `team-project-dashboard/db/password`
   - JWT secret (optional): `team-project-dashboard/jwt/secret`

### Deploy Infrastructure

1. **Initialize Terraform:**
   ```bash
   terraform init -backend-config=backend-config.hcl
   ```

2. **Validate configuration:**
   ```bash
   terraform validate
   terraform fmt -recursive
   ```

3. **Plan changes:**
   ```bash
   terraform plan
   ```

4. **Apply infrastructure:**
   ```bash
   terraform apply
   ```

**Expected Duration:** 15-30 minutes

### Verify Infrastructure

After `terraform apply` completes, verify:

1. **ALB (Application Load Balancer):**
   - Get DNS name from Terraform output
   - Test health endpoint: `curl http://<alb-dns>/health`
   - Check in AWS Console: EC2 → Load Balancers

2. **ECS Services:**
   - Verify cluster exists: ECS Console → Clusters
   - Check service is running with desired task count
   - Verify tasks are healthy

3. **RDS Database:**
   - Check instance status is "available"
   - Verify endpoint in Terraform output
   - Test connectivity (if possible)

4. **ElastiCache (Redis):**
   - Verify cluster status is "available"
   - Check endpoint configuration

5. **CloudWatch:**
   - Verify log groups exist: `/ecs/${PROJECT_NAME}-${ENVIRONMENT}-api`
   - Check dashboard: CloudWatch → Dashboards
   - Verify alarms are created

6. **SNS Topics:**
   - Verify topic exists for alarm notifications
   - Subscribe email addresses for alerts

### Common Issues

- **State lock:** Another process is using Terraform state
- **Missing secrets:** Ensure all required secrets exist in Secrets Manager
- **Permission errors:** Verify IAM permissions for Terraform execution role
- **Resource conflicts:** Check for existing resources with same names

---

## 3. Rollback Procedures

### Terraform Rollback

**Option 1: Revert Git Commit**
1. Identify problematic commit: `git log`
2. Revert commit: `git revert <commit-hash>`
3. Reapply: `terraform plan` then `terraform apply`

**Option 2: Restore Previous State**
1. If using S3 versioning, restore previous state file
2. Refresh Terraform: `terraform refresh`
3. Apply changes: `terraform apply`

### ECS Service Rollback

**Rollback to Previous Task Definition:**
1. List recent task definitions in ECS Console
2. Select previous task definition
3. Update ECS service to use previous task definition
4. Wait for service to stabilize

**Rollback to Previous ECR Image:**
1. List ECR images to find previous version
2. Create new task definition with previous image
3. Update ECS service with new task definition
4. Monitor deployment until complete

**Quick Rollback:**
- Force new deployment: Updates service with same task definition but restarts tasks

### Frontend Rollback

1. **S3 Versioning:**
   - List object versions in S3 bucket
   - Restore previous version of files
   - Upload restored files to S3

2. **CloudFront Invalidation:**
   - Create invalidation for all paths (`/*`)
   - Wait for invalidation to complete

**Alternative:** Restore from Git commit, rebuild, and redeploy

### Database Rollback

⚠️ **Warning:** Database rollbacks are destructive and should only be used when absolutely necessary.

1. **From Snapshot:**
   - List available RDS snapshots
   - Restore from snapshot (creates new instance)
   - Update application to use restored database

2. **Point-in-Time Restore:**
   - Restore to specific time within backup retention period
   - Creates new RDS instance
   - Update application configuration

---

## 4. Recovery Procedures

### Inspecting CloudWatch Logs

**View ECS Service Logs:**
- Navigate to CloudWatch → Log groups → `/ecs/${PROJECT_NAME}-${ENVIRONMENT}-api`
- Filter for errors or specific patterns
- View real-time logs with "Tail" option

**View X-Ray Traces:**
- Navigate to X-Ray → Service map
- View traces for failed requests
- Analyze error patterns

### Inspecting CloudWatch Metrics

**ECS Metrics:**
- CPU Utilization: Monitor for high usage
- Memory Utilization: Check for memory pressure
- Task Count: Verify desired vs running tasks

**ALB Metrics:**
- Request Count: Monitor traffic volume
- 5xx Error Count: Track error rates
- Target Response Time: Check latency

**RDS Metrics:**
- CPU Utilization: Monitor database load
- Database Connections: Check connection pool
- Free Storage Space: Monitor disk usage

### Inspecting CloudWatch Alarms

- View all alarms: CloudWatch → Alarms
- Check alarm state (OK, ALARM, INSUFFICIENT_DATA)
- Review alarm history for recent state changes
- Verify SNS notifications are configured

### Common Failure Modes and Resolution

#### ECS Tasks Failing to Start

**Symptoms:**
- Service shows 0 running tasks
- Tasks in STOPPED state
- Health checks failing

**Diagnosis:**
- Check ECS service events in Console
- Review task stopped reason
- Check CloudWatch logs for errors

**Common Causes:**
- Image pull failures (ECR permissions)
- Secrets Manager access issues
- Health check failures
- Resource constraints (CPU/memory)

**Resolution:**
- Verify IAM roles have required permissions
- Check ECR image exists and is accessible
- Review health check configuration
- Verify task definition resource limits
- Force new deployment to restart tasks

#### Database Connection Timeouts

**Symptoms:**
- Connection timeout errors in logs
- 500 errors from API
- Database unavailable

**Diagnosis:**
- Check RDS instance status
- Verify security group rules
- Test connectivity from ECS tasks

**Resolution:**
- Verify security groups allow traffic from ECS to RDS
- Check RDS endpoint in Secrets Manager
- Verify RDS instance is available (not rebooting)
- Restart RDS instance if needed

#### High Error Rate (5xx Errors)

**Symptoms:**
- ALB 5xx error rate alarm triggered
- High error count in metrics
- User complaints

**Diagnosis:**
- Check application logs for error patterns
- Review CloudWatch metrics for error spikes
- Check X-Ray traces for failed requests

**Resolution:**
- Identify root cause from logs
- Check resource utilization (CPU, memory, database)
- Scale up services if resource constrained
- Rollback if recent deployment caused issues

#### High Latency

**Symptoms:**
- ALB latency alarm triggered
- Slow response times
- User complaints

**Diagnosis:**
- Check ALB target response time metrics
- Review RDS performance insights
- Check ElastiCache metrics

**Resolution:**
- Optimize database queries
- Check cache hit rates
- Scale up resources (ECS tasks, RDS instance)
- Review application code for performance issues

---

## 5. Scaling Procedures

### Local Scaling (Docker Compose)

**Scale Services:**
- Scale API: `docker compose up -d --scale api=3`
- Scale multiple services: `docker compose up -d --scale api=2 --scale web=2`

**Docker Compose Overrides:**
- Create `docker-compose.override.yml` for custom scaling
- Use multiple compose files: `docker compose -f docker-compose.yml -f docker-compose.override.yml up -d`

### Cloud Scaling (ECS)

**Manual Scaling:**
- Update desired count in ECS Console
- Or use AWS CLI: Update service desired count
- Monitor service until tasks are running

**Auto-Scaling:**
- Configure target tracking scaling policies
- Set min/max capacity limits
- Monitor scaling activities in CloudWatch

**Scaling Policies:**
- CPU-based: Scale based on CPU utilization (target: 70%)
- Memory-based: Scale based on memory utilization (target: 80%)
- Custom metrics: Scale based on application-specific metrics

### RDS Scaling

**Vertical Scaling (Instance Class):**
- Modify RDS instance class in Console
- Choose "Apply immediately" for immediate change
- Monitor modification progress
- Note: Causes brief downtime (seconds to minutes)

**Storage Scaling:**
- RDS auto-scales storage up to max_allocated_storage
- Increase max_allocated_storage limit if needed
- No downtime for storage scaling

### ElastiCache Scaling

**Modify Cluster:**
- Change node type or number of nodes
- Requires cluster replacement (downtime)
- Plan maintenance window for scaling

---

## 6. Testing Alerts

### Subscribe to SNS Alerts

1. **Get SNS Topic ARN:**
   - Find in CloudWatch → Alarms → Select alarm → Actions
   - Or in SNS Console → Topics

2. **Subscribe Email:**
   - Navigate to SNS Topic
   - Click "Create subscription"
   - Select "Email" protocol
   - Enter email address
   - Confirm subscription via email

### Test Alert Delivery

**Test 1: Direct SNS Message**
- Publish test message to SNS topic
- Verify email received within 1-2 minutes

**Test 2: Manually Trigger Alarm**
- Navigate to CloudWatch → Alarms
- Select alarm (e.g., 5xx error rate)
- Click "Actions" → "Set alarm state"
- Set state to "ALARM" with test reason
- Verify email notification received

**Test 3: Trigger CPU Alarm**
- Manually set ECS CPU alarm to ALARM state
- Verify email notification with alarm details

### Synthetic Alert Testing

**Trigger Synthetic 5xx Errors:**
- Generate load to endpoint that returns errors
- Monitor error rate in CloudWatch metrics
- Verify 5xx error rate alarm triggers
- Check email notification received

**Trigger CPU Spike:**
- Generate high CPU load on application
- Monitor CPU utilization in CloudWatch
- Verify CPU alarm triggers when threshold exceeded
- Check email notification received

**Trigger Latency Test:**
- Add artificial delay to application endpoint
- Generate load to slow endpoint
- Monitor response time metrics
- Verify latency alarm triggers
- Check email notification received

### Validate SNS Email Notifications

1. **Check Subscription Status:**
   - Navigate to SNS Topic → Subscriptions
   - Verify status is "Confirmed"
   - Check endpoint (email address)

2. **Verify Email Delivery:**
   - Check email inbox (including spam folder)
   - Verify email contains alarm details
   - Check timestamp matches alarm time

3. **Test Multiple Subscriptions:**
   - Add additional email subscriptions
   - Test that all subscribers receive notifications

### Confirm Dashboards Are Updating

**View CloudWatch Dashboard:**
- Navigate to CloudWatch → Dashboards
- Select dashboard: `${PROJECT_NAME}-${ENVIRONMENT}-dashboard`
- Verify widgets show recent data:
  - ECS CPU/Memory utilization
  - ALB request metrics
  - RDS metrics
  - ElastiCache metrics

**Verify Metrics Are Updating:**
- Check metric data points are recent (within last 5-10 minutes)
- Verify graphs show activity
- Check for gaps in data (indicates issues)

### Common Alarms Reference

| Alarm Name | Metric | Threshold | Description |
|------------|--------|-----------|-------------|
| `alb-5xx-error-rate` | 5xx Error Rate % | >5% | ALB 5xx error rate |
| `alb-high-response-time` | TargetResponseTime | >2.0s | ALB response time |
| `ecs-api-cpu-high` | CPUUtilization | >80% | ECS CPU utilization |
| `ecs-api-memory-high` | MemoryUtilization | >80% | ECS memory utilization |
| `rds-cpu-high` | CPUUtilization | >80% | RDS CPU utilization |
| `rds-connections-high` | DatabaseConnections | >80% of max | RDS connections |
| `rds-free-storage-low` | FreeStorageSpace | <2GB | RDS free storage |
| `cache-cpu-high` | CPUUtilization | >80% | ElastiCache CPU |

---

## Quick Reference

### Environment Variables

```bash
export PROJECT_NAME="team-project-dashboard"
export ENVIRONMENT="staging"
export AWS_REGION="us-east-1"
export CLUSTER_NAME="${PROJECT_NAME}-${ENVIRONMENT}-cluster"
export SERVICE_NAME="${PROJECT_NAME}-${ENVIRONMENT}-api-service"
```

### Key Locations

- **Infrastructure Code:** `ops/iac/`
- **Application Code:** `packages/api/` and `packages/web/`
- **Docker Compose:** `packages/docker-compose.yml`
- **Terraform State:** S3 bucket (configured in `backend-config.hcl`)
- **CloudWatch Logs:** `/ecs/${PROJECT_NAME}-${ENVIRONMENT}-api`
- **CloudWatch Dashboard:** `${PROJECT_NAME}-${ENVIRONMENT}-dashboard`

### Useful AWS Console Links

- **ECS Console:** https://console.aws.amazon.com/ecs/v2/clusters
- **CloudWatch Logs:** https://console.aws.amazon.com/cloudwatch/home#logsV2:log-groups
- **CloudWatch Dashboards:** https://console.aws.amazon.com/cloudwatch/home#dashboards:
- **RDS Console:** https://console.aws.amazon.com/rds/home#databases:
- **SNS Console:** https://console.aws.amazon.com/sns/v3/home#/topics

### Emergency Contacts

- **On-Call Engineer:** [Contact Information]
- **DevOps Team:** [Contact Information]
- **AWS Support:** https://console.aws.amazon.com/support

---

**Document Version**: 1.0  
**Last Updated**: [Date]  
**Maintained By**: DevOps Team

**Remember:** When in doubt, check CloudWatch logs first. Most issues are visible in application or infrastructure logs.
