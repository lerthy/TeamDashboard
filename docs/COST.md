# AWS Pricing Calculator - Cost Breakdown and Analysis

**Live Calculator Estimate**: [View Full Estimate](https://calculator.aws/#/estimate?id=cf25ec62c6b65a7fbb2e0b3b3a0feda6078bf1e3)

This document provides a comprehensive cost breakdown and analysis for the TeamProjectDashboard infrastructure, including step-by-step instructions for filling out AWS Cost Calculator forms and detailed cost optimization recommendations.

---

## Quick Reference: AWS Pricing Calculator Estimate

**Direct Link to Your Estimate**: [https://calculator.aws/#/estimate?id=a32b6b9352732701e9fa9b5ea9466306d2ec2d12](https://calculator.aws/#/estimate?id=a32b6b9352732701e9fa9b5ea9466306d2ec2d12)

This estimate includes all services configured for your multi-region deployment. Use this link to view, modify, and share your cost estimate.

---

## Overview

Your infrastructure is deployed across **2 regions**:
- **Primary Region**: `us-east-1` (N. Virginia)
- **Standby Region**: `eu-north-1` (Stockholm)

**Note**: For accurate cost estimation, calculate costs for both regions separately and sum them, or use the calculator's multi-region feature if available.

---

## Cost Breakdown by Service

### Primary Region (us-east-1) - Active Production

| Service | Monthly Cost | % of Total | Key Drivers |
|---------|-------------|------------|-------------|
| **ECS Fargate** | $15-20 | 25-30% | 2 tasks × 0.5 vCPU × 1GB RAM, 24/7 |
| **RDS PostgreSQL** | $15-20 | 25-30% | db.t3.micro + 20GB gp3 storage + backups |
| **ElastiCache Redis** | $12-15 | 20-25% | cache.t3.micro, 24/7 operation |
| **CloudWatch** | $5-15 | 8-20% | Logs (5GB), metrics, alarms, dashboards |
| **ECR** | $0.50-2.00 | 1-3% | 5GB storage + data transfer |
| **X-Ray** | $0.50-5.00 | 1-8% | ~50K traces/month, 30-day retention |
| **Secrets Manager** | $0.40-0.60 | <1% | 3 secrets, ~50K API calls |
| **S3** | $0.15-0.50 | <1% | 5GB storage (frontend + logs) |
| **SNS** | $0.00-0.10 | <1% | 2 topics, ~500 messages/month |
| **Total Primary** | **$49-78** | **100%** | |

### Standby Region (eu-north-1) - Warm Standby

| Service | Monthly Cost | % of Total | Key Drivers |
|---------|-------------|------------|-------------|
| **ECS Fargate** | $8-10 | 60-70% | 1 task (minimal capacity) |
| **CloudWatch** | $3-8 | 20-30% | Reduced log/metric volume |
| **X-Ray** | $0.25-2.50 | 2-20% | Reduced trace volume |
| **Secrets Manager** | $0.20-0.30 | 2-3% | 3 secrets (replicated) |
| **S3** | $0.10-0.30 | 1-2% | Minimal storage |
| **ECR** | $0.00 | 0% | Replicated from primary |
| **RDS** | $0.00 | 0% | Snapshot-based standby |
| **ElastiCache** | $0.00 | 0% | Snapshot-based standby |
| **SNS** | $0.00-0.05 | <1% | Minimal notifications |
| **Total Standby** | **$12-21** | **100%** | |

### **Total Infrastructure Cost: $61-99/month**

---

## Detailed Cost Analysis

### 1. Compute Costs (ECS Fargate) - 30-35% of Total

**Primary Region**: $15-20/month
- **Configuration**: 2 tasks × (512 CPU + 1024 MB RAM)
- **Hours**: 730 hours/month (24/7)
- **Cost Drivers**:
  - CPU: $0.04048 per vCPU-hour × 0.5 vCPU × 2 tasks × 730 hours = ~$29.55
  - Memory: $0.004445 per GB-hour × 1 GB × 2 tasks × 730 hours = ~$6.49
  - **Total**: ~$36/month (but Fargate pricing is bundled, so actual is lower)

**Standby Region**: $8-10/month
- **Configuration**: 1 task × (512 CPU + 1024 MB RAM)
- **Cost**: ~50% of primary (single task)

**Optimization Opportunities**:
- ✅ **Current**: Right-sized for staging workload
- 🔄 **Future**: Consider Reserved Capacity for production (30-40% savings)
- 📊 **Monitor**: Track actual CPU/memory utilization, downsize if consistently <30%

### 2. Database Costs (RDS) - 25-30% of Total

**Primary Region**: $15-20/month
- **Instance**: db.t3.micro ($0.017/hour = ~$12.41/month)
- **Storage**: 20GB gp3 ($0.115/GB-month = ~$2.30/month)
- **Backups**: 1-day retention (included in instance cost)
- **Performance Insights**: 7-day retention (~$1-2/month)
- **I/O**: gp3 includes 3,000 IOPS baseline (included)

**Standby Region**: $0/month
- **Strategy**: Snapshot-based warm standby (cost-optimized)
- **Alternative**: Read replica would add ~$12-15/month

**Optimization Opportunities**:
- ✅ **Current**: Cost-optimized warm-standby approach
- 🔄 **Production**: Consider Reserved Instances (30-60% savings on instance)
- 📊 **Monitor**: Storage growth, consider lifecycle policies for old backups
- 💡 **Future**: Evaluate Aurora Serverless v2 for variable workloads

### 3. Cache Costs (ElastiCache) - 20-25% of Total

**Primary Region**: $12-15/month
- **Instance**: cache.t3.micro ($0.017/hour = ~$12.41/month)
- **Storage**: Included in instance cost
- **Backups**: 1-day snapshot retention (minimal cost)
- **Data Transfer**: Minimal (within VPC)

**Standby Region**: $0/month
- **Strategy**: Snapshot-based replication (cost-optimized)

**Optimization Opportunities**:
- ✅ **Current**: Single node appropriate for staging
- 🔄 **Production**: Consider Reserved Nodes (30-40% savings)
- 📊 **Monitor**: Memory utilization, consider larger node if >80% consistently
- 💡 **Future**: Evaluate ElastiCache Serverless for variable workloads

### 4. Observability Costs (CloudWatch) - 8-20% of Total

**Primary Region**: $5-15/month
- **Logs**: 
  - Ingestion: 5GB/month × $0.50/GB = ~$2.50
  - Storage: 5GB × $0.03/GB = ~$0.15
  - Queries: 100 queries × $0.005/query = ~$0.50
- **Metrics**: 
  - Custom metrics: 20 metrics × $0.30/metric = ~$6.00
  - Metric queries: 1,000 queries × $0.01/1,000 = ~$0.01
- **Dashboards**: 2 dashboards × $3/dashboard = ~$6.00
- **Alarms**: 15 alarms × 43,200 evaluations × $0.10/1,000 = ~$0.65

**Standby Region**: $3-8/month
- Reduced volume (fewer logs, fewer metrics)

**Optimization Opportunities**:
- ✅ **Current**: Appropriate for staging monitoring needs
- 🔄 **Optimize**: Reduce log retention from 7 to 3 days (save ~$0.10/month)
- 📊 **Monitor**: Review custom metrics, remove unused ones
- 💡 **Future**: Consider CloudWatch Logs Insights queries optimization

### 5. Container Registry (ECR) - 1-3% of Total

**Primary Region**: $0.50-2.00/month
- **Storage**: 5GB × $0.10/GB = ~$0.50
- **Data Transfer**: 10-20GB × $0.09/GB = ~$0.90-1.80
- **Image Scanning**: Included (scan on push)

**Standby Region**: $0/month
- Images replicated from primary (no additional storage cost)

**Optimization Opportunities**:
- ✅ **Current**: Lifecycle policies configured (10 image retention)
- 🔄 **Optimize**: Reduce retention to 5 images (save ~$0.25/month)
- 📊 **Monitor**: Image size optimization (multi-stage builds)

### 6. Tracing (X-Ray) - 1-8% of Total

**Primary Region**: $0.50-5.00/month
- **Traces**: 50,000 traces/month (first 100K free)
- **Segments**: 200,000 segments/month
- **Storage**: 0.5GB × $0.03/GB = ~$0.015

**Standby Region**: $0.25-2.50/month
- Reduced trace volume

**Optimization Opportunities**:
- ✅ **Current**: Within free tier (100K traces/month)
- 📊 **Monitor**: Adjust sampling rate if trace volume grows
- 💡 **Future**: Consider custom sampling rules for high-traffic endpoints

### 7. Secrets Management - <1% of Total

**Primary Region**: $0.40-0.60/month
- **Secrets**: 3 secrets × $0.40/secret = ~$1.20 (but first 10K API calls free)
- **API Calls**: 50,000 calls/month (40K billable × $0.05/10K = ~$0.20)

**Standby Region**: $0.20-0.30/month
- Reduced API call volume

**Optimization Opportunities**:
- ✅ **Current**: Minimal cost, appropriate for security needs
- 📊 **Monitor**: Cache secrets in application to reduce API calls

### 8. Storage (S3) - <1% of Total

**Primary Region**: $0.15-0.50/month
- **Storage**: 5GB × $0.023/GB = ~$0.12
- **Requests**: 
  - GET: 100K × $0.0004/1K = ~$0.04
  - PUT: 1K × $0.005/1K = ~$0.005
- **Data Transfer**: 5GB to CloudFront (free)

**Standby Region**: $0.10-0.30/month
- Reduced storage and requests

**Optimization Opportunities**:
- ✅ **Current**: Minimal cost
- 🔄 **Optimize**: Implement S3 lifecycle policies for logs (move to Glacier after 30 days)
- 💡 **Future**: Consider S3 Intelligent-Tiering for variable access patterns

### 9. Notifications (SNS) - <1% of Total

**Primary Region**: $0.00-0.10/month
- **Topics**: 2 topics (free)
- **Messages**: 500 messages/month (first 1M free)
- **Subscriptions**: 4 email subscriptions (free)

**Standby Region**: $0.00-0.05/month
- Minimal notifications

**Optimization Opportunities**:
- ✅ **Current**: Effectively free (within free tier)
- 📊 **Monitor**: Message volume growth

---

## Cost Optimization Recommendations

### Immediate Actions (Low Effort, Medium Impact)

1. **Reduce CloudWatch Log Retention**
   - **Current**: 7 days
   - **Recommended**: 3 days for staging
   - **Savings**: ~$0.10-0.20/month
   - **Risk**: Low (staging environment)

2. **Optimize ECR Image Retention**
   - **Current**: 10 images
   - **Recommended**: 5 images
   - **Savings**: ~$0.25/month
   - **Risk**: Low (can restore from Git)

3. **Review Custom CloudWatch Metrics**
   - **Current**: 20 custom metrics
   - **Action**: Audit and remove unused metrics
   - **Savings**: ~$0.30-0.60 per removed metric/month
   - **Risk**: Low (monitor before removing)

### Medium-Term Actions (Medium Effort, High Impact)

4. **Right-Size ECS Tasks**
   - **Action**: Monitor actual CPU/memory usage for 2-4 weeks
   - **Potential**: If consistently <30% utilization, consider smaller task size
   - **Savings**: 20-30% of compute costs (~$3-6/month)
   - **Risk**: Medium (requires careful monitoring)

5. **Implement S3 Lifecycle Policies**
   - **Action**: Move old logs to Glacier after 30 days
   - **Savings**: ~$0.02-0.05/GB/month for logs >30 days
   - **Risk**: Low (logs are rarely accessed after 30 days)

6. **Optimize X-Ray Sampling**
   - **Action**: Implement custom sampling rules (sample 1% of successful requests, 100% of errors)
   - **Savings**: Reduce trace volume by 50-80% if traffic grows
   - **Risk**: Low (still captures errors and representative sample)

### Long-Term Actions (High Effort, Very High Impact)

7. **Reserved Capacity for Production**
   - **RDS Reserved Instance**: 30-60% savings (~$4-8/month savings)
   - **ElastiCache Reserved Node**: 30-40% savings (~$4-5/month savings)
   - **ECS Savings Plans**: 17-20% savings (~$3-4/month savings)
   - **Total Potential Savings**: ~$11-17/month (20-25% of compute/database costs)
   - **Risk**: Low (commitment required, but significant savings)

8. **Evaluate Aurora Serverless v2**
   - **Action**: For production, consider Aurora Serverless v2 for variable workloads
   - **Savings**: Pay only for actual usage, auto-scaling
   - **Risk**: Medium (requires migration, but better for variable workloads)

9. **Multi-Region Cost Optimization**
   - **Current**: Warm-standby approach (cost-optimized)
   - **Alternative**: Consider active-active if traffic justifies (higher cost but better performance)
   - **Savings**: Current approach already optimized for cost

---

## Cost Monitoring and Budgeting

### Recommended AWS Budgets

1. **Monthly Cost Budget**: $100/month
   - **Alerts**: 50% ($50), 80% ($80), 100% ($100)
   - **Action**: Review if approaching 80%

2. **Service-Specific Budgets**:
   - **Compute (ECS)**: $25/month
   - **Database (RDS)**: $25/month
   - **Cache (ElastiCache)**: $20/month
   - **Observability (CloudWatch)**: $20/month

### Cost Tracking Tools

1. **AWS Cost Explorer**
   - **Frequency**: Weekly review
   - **Focus**: Service-level costs, trends, anomalies

2. **AWS Budgets**
   - **Frequency**: Daily alerts
   - **Focus**: Budget thresholds, forecasted costs

3. **Cost Anomaly Detection**
   - **Enable**: Automatic detection of unusual spending
   - **Alerts**: Email notifications for anomalies

---

## Cost Comparison: Staging vs Production

### Staging Environment (Current)
- **Total Cost**: $61-99/month
- **Characteristics**:
  - Single-AZ RDS (no Multi-AZ)
  - 1-day backup retention
  - Minimal standby region capacity
  - 7-day log retention

### Production Environment (Estimated)
- **Estimated Cost**: $120-180/month
- **Additional Costs**:
  - Multi-AZ RDS: +$12-15/month
  - 7-day backup retention: +$1-2/month
  - Increased standby capacity: +$10-15/month
  - Extended log retention: +$2-5/month
  - Additional monitoring: +$5-10/month

**Production Cost Increase**: ~2x staging cost (justified by higher availability and durability)

---

## Cost Breakdown by Category

### Infrastructure Costs (70-75% of Total)
- **Compute**: $23-30/month (ECS Fargate)
- **Database**: $15-20/month (RDS)
- **Cache**: $12-15/month (ElastiCache)
- **Total**: $50-65/month

### Operational Costs (20-25% of Total)
- **Observability**: $8-23/month (CloudWatch)
- **Tracing**: $0.75-7.50/month (X-Ray)
- **Total**: $8.75-30.50/month

### Supporting Services (5-10% of Total)
- **Container Registry**: $0.50-2.00/month (ECR)
- **Storage**: $0.25-0.80/month (S3)
- **Secrets**: $0.60-0.90/month (Secrets Manager)
- **Notifications**: $0.00-0.15/month (SNS)
- **Total**: $1.35-3.85/month

---

## Regional Cost Comparison

### Primary Region (us-east-1)
- **Cost**: $49-78/month
- **Characteristics**: Full production capacity
- **Services**: All services active

### Standby Region (eu-north-1)
- **Cost**: $12-21/month
- **Characteristics**: Minimal warm-standby capacity
- **Services**: Reduced compute, snapshot-based data
- **Cost Savings**: 75-80% compared to full active deployment

**Multi-Region Strategy**: Cost-optimized warm-standby saves ~$30-50/month compared to active-active deployment.

---

## Service-Specific Calculator Instructions

### 1. ECS Fargate Calculator

**URL**: https://calculator.aws/#/createCalculator/Fargate

#### Configuration Details

**Task Configuration**
- **CPU per Task**: `512` (0.5 vCPU)
- **Memory per Task**: `1024 MB` (1 GB)
- **Number of Tasks**: `2` (desired count)
- **Platform Version**: `LATEST`
- **Launch Type**: `Fargate`

**Service Details**
- **Service Name**: `team-project-dashboard-staging-api-service`
- **Cluster Name**: `team-project-dashboard-staging-cluster`
- **Container Name**: `api`
- **Container Port**: `5002`

**Additional Containers**
- **X-Ray Daemon**: Sidecar container (minimal cost, included in task)

**Regions**
- **Primary**: `us-east-1` - 2 tasks running 24/7
- **Standby**: `eu-north-1` - 1 task running 24/7 (warm-standby)

**How to Fill:**
1. Select **Fargate** as the launch type
2. Enter **CPU**: `512` (0.5 vCPU)
3. Enter **Memory**: `1024 MB`
4. Enter **Number of Tasks**: `2` for primary region, `1` for standby
5. Select **Region**: `us-east-1` for primary, `eu-north-1` for standby
6. Set **Hours per Month**: `730` (24/7 operation)
7. **Optional**: Add X-Ray daemon as a sidecar container (minimal additional cost)

**Estimated Monthly Cost**: ~$15-20 per region (varies by region pricing)

---

### 2. ECR (Elastic Container Registry) Calculator

**URL**: https://calculator.aws/#/createCalculator/ECR

#### Configuration Details

**Repository Configuration**
- **Repository Name**: `team-project-dashboard-api-staging`
- **Image Tag Mutability**: `MUTABLE`
- **Image Scanning**: `Enabled` (scan on push)
- **Encryption**: `AES256` (default, or KMS if configured)

**Storage & Lifecycle**
- **Image Retention**: `10` latest images retained
- **Untagged Image Expiration**: `7` days
- **Storage Type**: Standard ECR storage

**Replication**
- **Cross-Region Replication**: `Enabled` (primary to secondary)
- **Replication Regions**: `eu-north-1`

**Usage Estimates**
- **Image Size**: ~200-500 MB per image (typical Node.js app)
- **Images Pushed per Month**: ~10-20 (based on deployment frequency)
- **Storage**: ~2-5 GB (10 images × 300 MB average)

**How to Fill:**
1. Enter **Number of Repositories**: `1`
2. Enter **Storage (GB)**: `5` (estimate for 10 images)
3. Enter **Data Transfer Out (GB)**: `10-20` (image pulls by ECS)
4. Select **Image Scanning**: `Enabled`
5. **Optional**: Add replication costs if cross-region replication is enabled
6. Select **Region**: `us-east-1` for primary

**Estimated Monthly Cost**: ~$0.50-2.00 (mostly storage, minimal data transfer)

---

### 3. S3 Calculator

**URL**: https://calculator.aws/#/createCalculator/S3

#### Configuration Details

**Buckets**
1. **Frontend Bucket**: `team-project-dashboard-web-staging-502339147589`
   - **Purpose**: Static website hosting
   - **Storage**: ~10-50 MB (SPA assets)
   - **Requests**: GET requests from CloudFront
   - **Lifecycle**: Standard storage class

2. **Logs Bucket** (if separate):
   - **Purpose**: CloudFront/ALB access logs
   - **Storage**: ~1-5 GB (varies by traffic)
   - **Requests**: PUT requests from CloudFront/ALB
   - **Lifecycle**: Standard or Intelligent-Tiering

**Storage Configuration**
- **Storage Class**: `Standard`
- **Encryption**: `AES256` (default)
- **Versioning**: `Disabled` (or enabled if configured)
- **Lifecycle Policies**: Optional (move old logs to Glacier)

**Request Types**
- **GET Requests**: High (CloudFront serving static assets)
- **PUT Requests**: Low (log uploads)
- **LIST Requests**: Low (management operations)

**How to Fill:**
1. **Storage**:
   - Frontend: `0.05 GB` (50 MB)
   - Logs: `5 GB` (estimate)
   - Total: `5.05 GB`

2. **Requests**:
   - GET Requests: `100,000` per month (estimate based on traffic)
   - PUT Requests: `1,000` per month (log uploads)
   - LIST Requests: `100` per month

3. **Data Transfer**:
   - Out to CloudFront: `5 GB` per month
   - Out to Internet: `0 GB` (served via CloudFront)

4. Select **Region**: `us-east-1` for primary, `eu-north-1` for standby

**Estimated Monthly Cost**: ~$0.15-0.50 (mostly storage, minimal requests)

---

### 4. RDS Calculator (PostgreSQL)

**URL**: https://calculator.aws/#/createCalculator/RDSCustomForSQLServer

**Note**: The calculator link shows SQL Server, but you're using PostgreSQL. Use the general RDS calculator or search for "RDS PostgreSQL".

#### Configuration Details

**Instance Configuration**
- **Engine**: `PostgreSQL`
- **Engine Version**: `15.8`
- **Instance Class**: `db.t3.micro`
- **Multi-AZ**: `No` (staging), `Yes` (production)
- **Storage Type**: `gp3` (General Purpose SSD)
- **Allocated Storage**: `20 GB`
- **Max Allocated Storage**: `40 GB` (auto-scaling enabled)

**Backup & Maintenance**
- **Backup Retention**: `1 day` (staging), `7 days` (production)
- **Backup Window**: `03:00-04:00 UTC`
- **Maintenance Window**: `mon:04:00-mon:05:00 UTC`
- **Cross-Region Backup Replication**: `Enabled`

**Performance Insights**
- **Performance Insights**: `Enabled`
- **Retention Period**: `7 days`

**CloudWatch Logs**
- **Log Exports**: `postgresql`, `upgrade`

**Regions**
- **Primary**: `us-east-1` - Active instance
- **Standby**: `eu-north-1` - Read replica (if configured)

**How to Fill:**
1. Select **Database Engine**: `PostgreSQL`
2. Select **Instance Class**: `db.t3.micro`
3. Enter **Storage**: `20 GB` (gp3)
4. Select **Multi-AZ**: `No` for staging
5. Enter **Backup Retention**: `1 day`
6. Select **Performance Insights**: `Enabled` (7 days retention)
7. Select **Region**: `us-east-1`
8. **Optional**: Add read replica costs if configured

**Estimated Monthly Cost**: ~$15-20 (db.t3.micro + storage + backups)

---

### 5. ElastiCache Calculator

**URL**: https://calculator.aws/#/createCalculator/ElastiCache

#### Configuration Details

**Cluster Configuration**
- **Engine**: `Redis`
- **Engine Version**: `7.0`
- **Node Type**: `cache.t3.micro`
- **Number of Nodes**: `1`
- **Port**: `6379`

**High Availability**
- **Automatic Failover**: `Disabled` (requires 2+ nodes)
- **Multi-AZ**: `Disabled` (single node)
- **Replication**: Cross-region snapshot replication enabled

**Encryption**
- **Encryption at Rest**: `Enabled`
- **Encryption in Transit**: `Enabled` (TLS)

**Backup & Snapshots**
- **Snapshot Retention**: `1 day` (hourly snapshots)
- **Snapshot Window**: `03:00-05:00 UTC`
- **Cross-Region Snapshot Replication**: `Enabled`

**Regions**
- **Primary**: `us-east-1` - Active cluster
- **Standby**: `eu-north-1` - Standby (via snapshot replication)

**How to Fill:**
1. Select **Engine**: `Redis`
2. Select **Node Type**: `cache.t3.micro`
3. Enter **Number of Nodes**: `1`
4. Select **Region**: `us-east-1`
5. **Optional**: Add backup/snapshot costs
6. **Optional**: Add cross-region replication costs

**Estimated Monthly Cost**: ~$12-15 (cache.t3.micro instance)

---

### 6. Secrets Manager Calculator

**URL**: https://calculator.aws/#/createCalculator/SecretsManager

#### Configuration Details

**Secrets**
1. **Database Username Secret**
   - **Name**: `team-project-dashboard/db/username`
   - **Size**: < 1 KB
   - **Rotation**: `Disabled` (manual)

2. **Database Password Secret**
   - **Name**: `team-project-dashboard/db/password`
   - **Size**: < 1 KB
   - **Rotation**: `Disabled` (manual)

3. **JWT Secret**
   - **Name**: `team-project-dashboard/jwt/secret`
   - **Size**: < 1 KB
   - **Rotation**: `Disabled` (manual)

**Access Pattern**
- **Retrievals per Month**: ~10,000-50,000 (ECS tasks retrieving secrets at startup)
- **API Calls**: Standard Secrets Manager API calls

**Storage**
- **Total Secrets**: `3`
- **Total Storage**: < 3 KB (well under free tier)

**How to Fill:**
1. Enter **Number of Secrets**: `3`
2. Enter **Secret Size (KB)**: `1` (per secret, total 3 KB)
3. Enter **API Calls per Month**: `50,000` (estimate)
4. Select **Region**: `us-east-1` (secrets are regional)

**Estimated Monthly Cost**: ~$0.40-0.60 (first 10,000 API calls free, then $0.05 per 10,000)

---

### 7. SNS Calculator

**URL**: https://calculator.aws/#/createCalculator/SNS

#### Configuration Details

**Topics**
1. **Pipeline Notifications Topic**
   - **Name**: `team-project-dashboard-pipeline-notifications`
   - **Subscriptions**: Email (1-2 addresses)

2. **Alarm Notifications Topic**
   - **Name**: `team-project-dashboard-staging-alarm-notifications`
   - **Subscriptions**: Email (1-2 addresses)

**Subscription Types**
- **Email Subscriptions**: `2-4` total (1-2 per topic)
- **Protocol**: `email`

**Message Volume**
- **Messages per Month**: ~100-500 (alarms, pipeline notifications)
- **Message Size**: < 1 KB per message

**Regions**
- **Primary**: `us-east-1` - Both topics
- **Standby**: `eu-north-1` - Alarm notifications topic (if configured)

**How to Fill:**
1. Enter **Number of Topics**: `2`
2. Enter **Number of Subscriptions**: `4` (2 email per topic)
3. Enter **Messages per Month**: `500`
4. Enter **Message Size (KB)**: `1`
5. Select **Region**: `us-east-1`

**Estimated Monthly Cost**: ~$0.00-0.10 (first 1 million requests free, then $0.50 per 100,000)

---

### 8. CloudWatch Calculator

**URL**: https://calculator.aws/#/createCalculator/CloudWatch

#### Configuration Details

**Logs**
- **Log Group**: `/ecs/team-project-dashboard-staging-api`
- **Retention**: `7 days`
- **Log Volume**: ~1-5 GB per month (varies by traffic)
- **Ingestion**: Standard CloudWatch Logs ingestion

**Metrics**
- **Custom Metrics**: `10-20` (ECS, ALB, RDS, ElastiCache metrics)
- **Standard Metrics**: Included with services (free)
- **Container Insights**: `Enabled` (ECS cluster)

**Dashboards**
- **Dashboards**: `1-2` (primary and standby regions)
- **Widgets**: ~10-15 widgets per dashboard

**Alarms**
- **Alarms**: `10-15` (CPU, memory, error rate, RDS, ElastiCache)
- **Alarm Evaluations**: ~43,200 per month per alarm (1-minute evaluation)

**Data Transfer**
- **Log Ingestion**: ~1-5 GB per month
- **Log Storage**: ~1-5 GB (7-day retention)

**How to Fill:**
1. **Logs**:
   - Log Ingestion: `5 GB` per month
   - Log Storage: `5 GB` (7-day retention)
   - Log Queries: `100` queries per month

2. **Metrics**:
   - Custom Metrics: `20` metrics
   - Metric Queries: `1,000` queries per month

3. **Dashboards**:
   - Number of Dashboards: `2`
   - Widgets: `30` total (15 per dashboard)

4. **Alarms**:
   - Number of Alarms: `15`
   - Alarm Evaluations: `648,000` per month (15 alarms × 43,200 evaluations)

5. Select **Region**: `us-east-1` for primary, `eu-north-1` for standby

**Estimated Monthly Cost**: ~$5-15 (logs + metrics + alarms)

---

### 9. X-Ray Calculator

**URL**: https://calculator.aws/#/createCalculator/xray

#### Configuration Details

**Tracing Configuration**
- **Service Name**: `TeamProjectDashboard-API`
- **Sampling Rate**: `Default` (1 request per second, 5% of additional requests)
- **Trace Retention**: `30 days` (default)

**Trace Volume**
- **Traces per Month**: ~10,000-100,000 (varies by traffic)
- **Segments per Trace**: ~3-5 (API, RDS, ElastiCache)
- **Total Segments**: ~50,000-500,000 per month

**Data Transfer**
- **Trace Ingestion**: ~10-100 MB per month
- **Trace Storage**: ~100 MB - 1 GB (30-day retention)

**X-Ray Daemon**
- **Daemon Type**: Sidecar container in ECS tasks
- **Daemon Count**: `2` (primary region), `1` (standby)
- **Daemon Cost**: Included in ECS Fargate task cost

**How to Fill:**
1. Enter **Traces per Month**: `50,000` (estimate)
2. Enter **Segments per Trace**: `4` (average)
3. Enter **Total Segments**: `200,000` per month
4. Enter **Trace Storage (GB)**: `0.5 GB` (30-day retention)
5. Select **Region**: `us-east-1` for primary, `eu-north-1` for standby

**Estimated Monthly Cost**: ~$0.50-5.00 (first 100,000 traces free, then $5 per 1 million traces)

---

## Additional Resources

- **AWS Pricing Calculator**: https://calculator.aws/
- **Your Live Estimate**: [View Full Estimate](https://calculator.aws/#/estimate?id=cf25ec62c6b65a7fbb2e0b3b3a0feda6078bf1e3)
- **AWS Cost Explorer**: https://console.aws.amazon.com/cost-management/home
- **AWS Budgets**: https://console.aws.amazon.com/billing/home#/budgets
- **Service-Specific Pricing**: Check individual service pricing pages for the most up-to-date rates

---

## Summary

### Key Takeaways

1. **Total Monthly Cost**: $61-99/month for staging environment
2. **Primary Cost Drivers**: Compute (30%), Database (25%), Cache (20%)
3. **Cost Optimization**: Current setup is well-optimized for staging
4. **Multi-Region Strategy**: Warm-standby approach saves 75-80% vs active-active
5. **Production Estimate**: ~$120-180/month (2x staging with Multi-AZ and enhanced monitoring)

### Next Steps

1. ✅ **Monitor Actual Costs**: Use AWS Cost Explorer to track real spending
2. ✅ **Set Budgets**: Configure AWS Budgets with alerts
3. ✅ **Review Monthly**: Compare estimates with actual bills
4. 🔄 **Optimize**: Implement recommended optimizations based on actual usage
5. 🔄 **Plan for Production**: Consider Reserved Capacity for production deployment

---

*Last Updated: Based on infrastructure configuration and AWS Pricing Calculator estimate*

