# AWS Infrastructure Configuration and Specifications

**Live Calculator Estimate**: [View Full Estimate](https://calculator.aws/#/estimate?id=4e7947a2fa32c09ceee878bacbea661193eb3c6d)

This document provides comprehensive infrastructure specifications and configurations for the TeamProjectDashboard infrastructure, including step-by-step instructions for filling out AWS Cost Calculator forms.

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

## Infrastructure Specifications by Service

### Primary Region (us-east-1) - Active Production

| Service | Configuration | Key Specifications |
|---------|-------------|-------------------|
| **ECS Fargate** | 2 tasks × 0.5 vCPU × 1GB RAM, 24/7 | Launch type: Fargate, Platform: LATEST |
| **RDS PostgreSQL** | db.t3.micro + 20GB gp3 storage + backups | Engine: PostgreSQL 15.8, Single-AZ |
| **ElastiCache Redis** | cache.t3.micro, 24/7 operation | Engine: Redis 7.0, Single node |
| **CloudWatch** | Logs (5GB), metrics, alarms, dashboards | 7-day log retention, 20 custom metrics |
| **ECR** | 5GB storage + data transfer | 10 image retention, cross-region replication |
| **X-Ray** | ~50K traces/month, 30-day retention | Default sampling rate |
| **Secrets Manager** | 3 secrets, ~50K API calls | Manual rotation |
| **S3** | 5GB storage (frontend + logs) | Standard storage class |
| **SNS** | 2 topics, ~500 messages/month | Email subscriptions |

### Standby Region (eu-north-1) - Warm Standby

| Service | Configuration | Key Specifications |
|---------|-------------|-------------------|
| **ECS Fargate** | 1 task (minimal capacity) | Reduced capacity for warm-standby |
| **CloudWatch** | Reduced log/metric volume | Lower retention and fewer metrics |
| **X-Ray** | Reduced trace volume | Lower sampling rate |
| **Secrets Manager** | 3 secrets (replicated) | Replicated from primary |
| **S3** | Minimal storage | Replicated from primary |
| **ECR** | Replicated from primary | Cross-region replication |
| **RDS** | Snapshot-based standby | No active instance |
| **ElastiCache** | Snapshot-based standby | No active cluster |
| **SNS** | Minimal notifications | Reduced message volume |

---

## Detailed Configuration Specifications

### 1. Compute (ECS Fargate)

**Primary Region**:
- **Configuration**: 2 tasks × (512 CPU + 1024 MB RAM)
- **Hours**: 730 hours/month (24/7)
- **Service Name**: `team-project-dashboard-staging-api-service`
- **Cluster Name**: `team-project-dashboard-staging-cluster`
- **Container Name**: `api`
- **Container Port**: `5002`
- **Platform Version**: `LATEST`
- **Launch Type**: `Fargate`

**Standby Region**:
- **Configuration**: 1 task × (512 CPU + 1024 MB RAM)
- **Purpose**: Warm-standby with minimal capacity

**Optimization Recommendations**:
- ✅ **Current**: Right-sized for staging workload
- 🔄 **Future**: Consider Reserved Capacity for production
- 📊 **Monitor**: Track actual CPU/memory utilization, downsize if consistently <30%

### 2. Database (RDS)

**Primary Region**:
- **Instance**: db.t3.micro
- **Engine**: PostgreSQL 15.8
- **Storage**: 20GB gp3 (General Purpose SSD)
- **Max Allocated Storage**: 40GB (auto-scaling enabled)
- **Multi-AZ**: No (staging), Yes (production)
- **Backups**: 1-day retention (staging), 7 days (production)
- **Backup Window**: 03:00-04:00 UTC
- **Maintenance Window**: mon:04:00-mon:05:00 UTC
- **Performance Insights**: Enabled (7-day retention)
- **CloudWatch Logs**: postgresql, upgrade exports
- **I/O**: gp3 includes 3,000 IOPS baseline

**Standby Region**:
- **Strategy**: Snapshot-based warm standby (cost-optimized)
- **Alternative**: Read replica (if high availability required)

**Optimization Recommendations**:
- ✅ **Current**: Cost-optimized warm-standby approach
- 🔄 **Production**: Consider Reserved Instances
- 📊 **Monitor**: Storage growth, consider lifecycle policies for old backups
- 💡 **Future**: Evaluate Aurora Serverless v2 for variable workloads

### 3. Cache (ElastiCache)

**Primary Region**:
- **Instance**: cache.t3.micro
- **Engine**: Redis 7.0
- **Number of Nodes**: 1
- **Port**: 6379
- **Storage**: Included in instance cost
- **Backups**: 1-day snapshot retention (hourly snapshots)
- **Snapshot Window**: 03:00-05:00 UTC
- **Encryption at Rest**: Enabled
- **Encryption in Transit**: Enabled (TLS)
- **Automatic Failover**: Disabled (requires 2+ nodes)
- **Multi-AZ**: Disabled (single node)

**Standby Region**:
- **Strategy**: Snapshot-based replication (cost-optimized)

**Optimization Recommendations**:
- ✅ **Current**: Single node appropriate for staging
- 🔄 **Production**: Consider Reserved Nodes
- 📊 **Monitor**: Memory utilization, consider larger node if >80% consistently
- 💡 **Future**: Evaluate ElastiCache Serverless for variable workloads

### 4. Observability (CloudWatch)

**Primary Region**:
- **Logs**: 
  - Log Group: `/ecs/team-project-dashboard-staging-api`
  - Retention: 7 days
  - Volume: ~1-5 GB per month
  - Queries: ~100 queries per month
- **Metrics**: 
  - Custom Metrics: 20 metrics (ECS, ALB, RDS, ElastiCache)
  - Standard Metrics: Included with services (free)
  - Metric Queries: ~1,000 queries per month
  - Container Insights: Enabled
- **Dashboards**: 1-2 dashboards (primary and standby regions)
  - Widgets: ~10-15 widgets per dashboard
- **Alarms**: 10-15 alarms
  - Types: CPU, memory, error rate, RDS, ElastiCache
  - Evaluation: 1-minute intervals (~43,200 evaluations/month per alarm)

**Standby Region**:
- Reduced volume (fewer logs, fewer metrics)

**Optimization Recommendations**:
- ✅ **Current**: Appropriate for staging monitoring needs
- 🔄 **Optimize**: Reduce log retention from 7 to 3 days for staging
- 📊 **Monitor**: Review custom metrics, remove unused ones
- 💡 **Future**: Consider CloudWatch Logs Insights queries optimization

### 5. Container Registry (ECR)

**Primary Region**:
- **Repository Name**: `team-project-dashboard-api-staging`
- **Image Tag Mutability**: MUTABLE
- **Image Scanning**: Enabled (scan on push)
- **Encryption**: AES256 (default, or KMS if configured)
- **Storage**: ~2-5 GB (10 images × 300 MB average)
- **Image Retention**: 10 latest images retained
- **Untagged Image Expiration**: 7 days
- **Storage Type**: Standard ECR storage
- **Image Size**: ~200-500 MB per image (typical Node.js app)
- **Images Pushed per Month**: ~10-20 (based on deployment frequency)
- **Data Transfer**: 10-20GB (image pulls by ECS)

**Standby Region**:
- Images replicated from primary (cross-region replication)
- **Replication Regions**: eu-north-1

**Optimization Recommendations**:
- ✅ **Current**: Lifecycle policies configured (10 image retention)
- 🔄 **Optimize**: Reduce retention to 5 images if needed
- 📊 **Monitor**: Image size optimization (multi-stage builds)

### 6. Tracing (X-Ray)

**Primary Region**:
- **Service Name**: `TeamProjectDashboard-API`
- **Sampling Rate**: Default (1 request per second, 5% of additional requests)
- **Trace Retention**: 30 days (default)
- **Traces per Month**: ~10,000-100,000 (varies by traffic)
- **Segments per Trace**: ~3-5 (API, RDS, ElastiCache)
- **Total Segments**: ~50,000-500,000 per month
- **Trace Ingestion**: ~10-100 MB per month
- **Trace Storage**: ~100 MB - 1 GB (30-day retention)
- **X-Ray Daemon**: Sidecar container in ECS tasks (2 daemons in primary)

**Standby Region**:
- Reduced trace volume
- **X-Ray Daemon**: 1 daemon (standby)

**Optimization Recommendations**:
- ✅ **Current**: Within free tier (100K traces/month)
- 📊 **Monitor**: Adjust sampling rate if trace volume grows
- 💡 **Future**: Consider custom sampling rules for high-traffic endpoints

### 7. Secrets Management

**Primary Region**:
- **Secrets**: 3 secrets
  1. Database Username: `team-project-dashboard/db/username` (< 1 KB)
  2. Database Password: `team-project-dashboard/db/password` (< 1 KB)
  3. JWT Secret: `team-project-dashboard/jwt/secret` (< 1 KB)
- **Rotation**: Disabled (manual)
- **Retrievals per Month**: ~10,000-50,000 (ECS tasks retrieving secrets at startup)
- **API Calls**: Standard Secrets Manager API calls
- **Total Storage**: < 3 KB (well under free tier)

**Standby Region**:
- Reduced API call volume
- Secrets replicated from primary

**Optimization Recommendations**:
- ✅ **Current**: Minimal cost, appropriate for security needs
- 📊 **Monitor**: Cache secrets in application to reduce API calls

### 8. Storage (S3)

**Primary Region**:
- **Buckets**:
  1. Frontend Bucket: `team-project-dashboard-web-staging-502339147589`
     - Purpose: Static website hosting
     - Storage: ~10-50 MB (SPA assets)
     - Requests: GET requests from CloudFront
     - Lifecycle: Standard storage class
  2. Logs Bucket (if separate):
     - Purpose: CloudFront/ALB access logs
     - Storage: ~1-5 GB (varies by traffic)
     - Requests: PUT requests from CloudFront/ALB
     - Lifecycle: Standard or Intelligent-Tiering
- **Storage Class**: Standard
- **Encryption**: AES256 (default)
- **Versioning**: Disabled (or enabled if configured)
- **Request Types**:
  - GET Requests: High (CloudFront serving static assets)
  - PUT Requests: Low (log uploads)
  - LIST Requests: Low (management operations)
- **Data Transfer**: 5GB to CloudFront (free)

**Standby Region**:
- Reduced storage and requests

**Optimization Recommendations**:
- ✅ **Current**: Minimal cost
- 🔄 **Optimize**: Implement S3 lifecycle policies for logs (move to Glacier after 30 days)
- 💡 **Future**: Consider S3 Intelligent-Tiering for variable access patterns

### 9. Notifications (SNS)

**Primary Region**:
- **Topics**: 2 topics
  1. Pipeline Notifications: `team-project-dashboard-pipeline-notifications`
  2. Alarm Notifications: `team-project-dashboard-staging-alarm-notifications`
- **Subscription Types**: Email
- **Email Subscriptions**: 2-4 total (1-2 per topic)
- **Message Volume**: ~100-500 messages/month (alarms, pipeline notifications)
- **Message Size**: < 1 KB per message

**Standby Region**:
- Minimal notifications
- Alarm notifications topic (if configured)

**Optimization Recommendations**:
- ✅ **Current**: Effectively free (within free tier)
- 📊 **Monitor**: Message volume growth

---

## Optimization Recommendations

### Immediate Actions (Low Effort, Medium Impact)

1. **Reduce CloudWatch Log Retention**
   - **Current**: 7 days
   - **Recommended**: 3 days for staging
   - **Risk**: Low (staging environment)

2. **Optimize ECR Image Retention**
   - **Current**: 10 images
   - **Recommended**: 5 images
   - **Risk**: Low (can restore from Git)

3. **Review Custom CloudWatch Metrics**
   - **Current**: 20 custom metrics
   - **Action**: Audit and remove unused metrics
   - **Risk**: Low (monitor before removing)

### Medium-Term Actions (Medium Effort, High Impact)

4. **Right-Size ECS Tasks**
   - **Action**: Monitor actual CPU/memory usage for 2-4 weeks
   - **Potential**: If consistently <30% utilization, consider smaller task size
   - **Risk**: Medium (requires careful monitoring)

5. **Implement S3 Lifecycle Policies**
   - **Action**: Move old logs to Glacier after 30 days
   - **Risk**: Low (logs are rarely accessed after 30 days)

6. **Optimize X-Ray Sampling**
   - **Action**: Implement custom sampling rules (sample 1% of successful requests, 100% of errors)
   - **Risk**: Low (still captures errors and representative sample)

### Long-Term Actions (High Effort, Very High Impact)

7. **Reserved Capacity for Production**
   - **RDS Reserved Instance**: Consider for production
   - **ElastiCache Reserved Node**: Consider for production
   - **ECS Savings Plans**: Consider for production
   - **Risk**: Low (commitment required, but significant savings)

8. **Evaluate Aurora Serverless v2**
   - **Action**: For production, consider Aurora Serverless v2 for variable workloads
   - **Risk**: Medium (requires migration, but better for variable workloads)

9. **Multi-Region Cost Optimization**
   - **Current**: Warm-standby approach (cost-optimized)
   - **Alternative**: Consider active-active if traffic justifies (higher cost but better performance)

---

## Cost Monitoring and Budgeting

### Recommended AWS Budgets

1. **Monthly Cost Budget**
   - **Alerts**: 50%, 80%, 100% thresholds
   - **Action**: Review if approaching 80%

2. **Service-Specific Budgets**:
   - **Compute (ECS)**: Monitor usage
   - **Database (RDS)**: Monitor usage
   - **Cache (ElastiCache)**: Monitor usage
   - **Observability (CloudWatch)**: Monitor usage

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

## Environment Comparison: Staging vs Production

### Staging Environment (Current)
- **Characteristics**:
  - Single-AZ RDS (no Multi-AZ)
  - 1-day backup retention
  - Minimal standby region capacity
  - 7-day log retention

### Production Environment (Recommended)
- **Additional Configurations**:
  - Multi-AZ RDS: Enabled
  - 7-day backup retention
  - Increased standby capacity
  - Extended log retention
  - Additional monitoring

**Production Considerations**: Higher availability and durability requirements

---

## Infrastructure Breakdown by Category

### Infrastructure Services (70-75% of Total)
- **Compute**: ECS Fargate (2 tasks primary, 1 task standby)
- **Database**: RDS PostgreSQL (db.t3.micro, 20GB gp3)
- **Cache**: ElastiCache Redis (cache.t3.micro, single node)

### Operational Services (20-25% of Total)
- **Observability**: CloudWatch (logs, metrics, alarms, dashboards)
- **Tracing**: X-Ray (distributed tracing)

### Supporting Services (5-10% of Total)
- **Container Registry**: ECR (image storage and replication)
- **Storage**: S3 (frontend assets and logs)
- **Secrets**: Secrets Manager (3 secrets)
- **Notifications**: SNS (2 topics, email subscriptions)

---

## Regional Configuration Comparison

### Primary Region (us-east-1)
- **Characteristics**: Full production capacity
- **Services**: All services active

### Standby Region (eu-north-1)
- **Characteristics**: Minimal warm-standby capacity
- **Services**: Reduced compute, snapshot-based data
- **Strategy**: Cost-optimized warm-standby (75-80% reduction vs full active deployment)

**Multi-Region Strategy**: Cost-optimized warm-standby approach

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
- **X-Ray Daemon**: Sidecar container (included in task)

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
7. **Optional**: Add X-Ray daemon as a sidecar container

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

1. **Infrastructure**: Multi-region deployment with warm-standby strategy
2. **Primary Cost Drivers**: Compute (ECS), Database (RDS), Cache (ElastiCache)
3. **Cost Optimization**: Current setup is well-optimized for staging
4. **Multi-Region Strategy**: Warm-standby approach (75-80% reduction vs active-active)
5. **Production Considerations**: Multi-AZ and enhanced monitoring for production

### Next Steps

1. ✅ **Monitor Actual Costs**: Use AWS Cost Explorer to track real spending
2. ✅ **Set Budgets**: Configure AWS Budgets with alerts
3. ✅ **Review Monthly**: Compare estimates with actual bills
4. 🔄 **Optimize**: Implement recommended optimizations based on actual usage
5. 🔄 **Plan for Production**: Consider Reserved Capacity for production deployment

---

*Last Updated: Based on infrastructure configuration and AWS Pricing Calculator estimate*
