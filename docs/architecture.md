## TeamProjectDashboard Architecture

This document provides a high-level and deep-dive view of the system's cloud architecture, including logical and physical diagrams and an explanation of all AWS components visible in the provided diagram. The platform is designed for high availability, security, observability, and cost-aware scalability across multiple AWS regions.

### Complete Architecture Diagram

![AWS Architecture Diagram](../images/Architecture_Diagram.png)

*The above diagram shows the complete multi-region AWS architecture with all components, networking topology, and data flows.*

### Key characteristics
- Multi‑region active/standby with regional isolation
- Global edge protection and content delivery
- Containerized stateless API on ECS Fargate
- Managed data stores in private subnets (RDS, ElastiCache)
- Centralized logs/metrics/traces and alerting
- CI/CD to Amazon ECR and ECS

---


##Why I Chose ECS Fargate for the Task Manager Application
The Task Manager application requires consistent API performance, persistent connections, and predictable backend behavior. When comparing ECS Fargate to a Serverless Lambda-based architecture, ECS provides several technical advantages for this type of workload.

1. Consistent and Predictable API Latency

ECS Fargate: Containers run continuously with no cold starts, providing stable response times.

Lambda: Functions may suffer from cold starts, causing increased latency during periods of low traffic.
For an app where users frequently read/update tasks, predictable low-latency responses are important.

2. Persistent Database Connections

ECS Fargate: Containers can maintain long-lived, pooled connections to RDS without interruption.

Lambda: Each invocation can open new database connections, creating spikes and requiring RDS Proxy to manage them.
The Task Manager relies heavily on read/write operations, making persistent connections more efficient.

3. Complex Application Logic

ECS Fargate: Supports complex backend structures (routers, middleware, authentication, caching layers) within a single containerized service.

Lambda: Works best with small, independent functions; complex backends become harder to manage and deploy.
The application’s API benefits from being deployed as a cohesive containerized service.

4. Continuous Runtime for Caching and Stateful Integrations

ECS Fargate: Allows the API to keep ongoing connections to Redis (ElastiCache) for faster caching operations.

Lambda: Redis connections must be re-established frequently due to the stateless nature of functions.
Constant caching is important for reducing database load and speeding up task retrieval.

5. Predictable Compute Requirements

ECS Fargate: CPU/memory resources are reserved and dedicated for the service.

Lambda: Compute power is assigned per invocation and may vary depending on memory configuration.
The Task Manager API benefits from fixed compute capacity for consistent throughput.

6. Clear Networking and Load Balancing Structure

ECS Fargate: Uses an Application Load Balancer with container-level health checks, stable routing, and standardized networking.

Lambda: API Gateway works well, but becomes more complex when dealing with authenticated sessions, WebSockets, or multi-endpoint APIs.
ECS provides a straightforward service-to-load-balancer architecture.


## Logical Architecture


#### 1. **User Access Layer**
- **Users** → Access the application through browsers
- **Route 53** → DNS resolution and traffic routing (can switch between primary and standby regions)
- **WAF** → Web Application Firewall protecting against attacks (one per region)
- **CloudFront** → Content Delivery Network serving static content and routing dynamic requests

#### 2. **Application Layer**
- **S3 Frontend** → Static website hosting for your frontend application
- **Load Balancer** → Distributes HTTP traffic from CloudFront to backend services
- **ECS Fargate** → Containerized API/backend service (stateless application logic)

#### 3. **Data Layer**
- **ElastiCache (Redis)** → In-memory cache for sessions and hot data
- **RDS** → Relational database for persistent data storage
- **Secrets Manager** → Secure storage for database credentials and sensitive configuration

#### 4. **CI/CD Layer**
- **CodeBuild** → Builds Docker images from source code
- **ECR** → Container registry storing application images
- **ECS Fargate** → Pulls images from ECR for deployment

#### 5. **Observability Layer**
- **X-Ray Daemon** → Collects application traces
- **X-Ray** → Analyzes and visualizes distributed traces
- **Observability Block** → Aggregates logs from S3 Frontend and metrics/logs from ECS Fargate
- **CloudWatch Dashboard** → Visualizes metrics and logs, generates alarms
- **Grafana** → Advanced metrics visualization and dashboards
- **Uptime Kuma** → Uptime monitoring and status page for service availability
- **SNS** → Sends alarms and notifications
- **External Notifications** → Slack and Email receive alerts from SNS

#### 6. **Data Replication**
- **DMS (Database Migration Service)** → Handles database replication/synchronization in primary region
- **RDS Replica** → Standby database in secondary region
- **ElastiCache Replica** → Standby cache in secondary region

### Logical Architecture Diagram

The diagram below shows the major components and how requests flow through the system at a conceptual level.

```mermaid
flowchart TB
  user[Users] --> r53[Route 53]
  r53 --> waf1[WAF Primary]
  r53 --> waf2[WAF Standby]
  
  waf1 --> cf1[CloudFront Primary]
  waf2 --> cf2[CloudFront Standby]
  
  cf1 --> s3fe1[S3 Frontend]
  cf1 --> alb1[Load Balancer]
  cf2 --> s3fe2[S3 Frontend Standby]
  cf2 --> alb2[Load Balancer Standby]
  
  alb1 --> ecs1[ECS Fargate API]
  alb2 --> ecs2[ECS Fargate API]
  
  ecs1 --> redis1[(ElastiCache Redis)]
  ecs1 --> rds1[(RDS Primary)]
  ecs1 --> secrets[Secrets Manager]
  
  ecs2 --> redis2[(ElastiCache Replica)]
  ecs2 --> rds2[(RDS Replica)]
  ecs2 --> secrets
  
  rds1 -. replicate .-> rds2
  redis1 -. replicate .-> redis2
  
  %% CI/CD
  codebuild[CodeBuild] --> ecr[ECR]
  ecr --> ecs1
  ecr --> ecs2
  
  %% Observability
  ecs1 -. logs/metrics .-> obs1[Observability]
  ecs1 -. traces .-> xray1[X-Ray Daemon]
  xray1 --> xray[X-Ray]
  s3fe1 -. logs .-> obs1
  obs1 --> cwdash[CloudWatch Dashboard]
  obs1 --> grafana[Grafana]
  obs1 --> uptime[Uptime Kuma]
  cwdash --> sns[SNS]
  sns --> slack[Slack]
  sns --> email[Email]
```

---

## Physical Architecture (Regions, VPCs, Subnets)

#### Global Services (Top Level)
- **Route 53** → Global DNS service routing traffic to primary or standby region
- **WAF** → Two instances:
  - WAF protecting CloudFront in `us-east-1` (primary)
  - WAF protecting CloudFront in `eu-north-1` (standby)
- **CloudFront** → Two distributions:
  - CloudFront in `us-east-1` (sends access logs to S3)
  - CloudFront in `eu-north-1` (sends queries logs to S3 standby)

#### Primary Region: `us-east-1` (Blue Dashed Box)

**VPC: default (ecs_vpc_igw)**
- **Internet Gateway**: `ecs_vpc_igw` - Enables internet connectivity

**Public A Subnet:**
- **Load Balancer** - Receives HTTP traffic from CloudFront, distributes to ECS Fargate
- **Security Group**: `sg` - Controls traffic to Load Balancer
- **NAT Gateway** - Connected to Load Balancer for outbound internet access

**Private A Subnet:**
- **ECS Fargate** - Containerized API service (receives traffic from Load Balancer)
- **X-Ray Daemon** - Collects traces from ECS Fargate and sends to X-Ray
- **Security Group**: `sg3` - Controls traffic to ECS Fargate
- **NAT Gateway**: `nat_gw2` - Allows ECS Fargate to access internet (pull images, external APIs)

**DB Subnet - Private:**
- **ElastiCache (Redis)** - Primary cache instance
- **RDS** - Primary database instance
- **DMS (Database Migration Service)** - Handles database replication/synchronization
- **Security Group**: `sg5` - Controls traffic to ElastiCache and RDS

**Public B Subnet:**
- Empty (reserved for future use)

**Storage & Compute:**
- **S3 Frontend** - Frontend static assets bucket (receives traffic from CloudFront, sends logs to Observability)
- **ECR** - Container registry (receives images from CodeBuild, provides images to ECS Fargate)
- **CodeBuild** - Builds and pushes Docker images to ECR
- **Secrets Manager** - Stores database credentials (provides credentials to ECS Fargate)

**Observability:**
- **X-Ray** - Receives traces from X-Ray Daemon
- **Observability Block** - Aggregates logs from S3 Frontend and logs/metrics from ECS Fargate
- **cloudwatch_dashboard** - Visualizes metrics, receives alarms from SNS
- **Grafana** - Advanced metrics visualization and dashboards
- **Uptime Kuma** - Uptime monitoring and status page for service availability
- **SNS** - Sends alarms to CloudWatch Dashboard, Slack, and Email

#### Standby Region: `eu-north-1` (Red Dashed Box)

**VPC: default (ecs_vpc_igw2)**
- **Internet Gateway**: `ecs_vpc_igw2` - Enables internet connectivity

**Public A Subnet:**
- **Load Balancer** - Receives HTTP traffic from CloudFront, distributes to ECS Fargate
- **Security Group**: `sg2` - Controls traffic to Load Balancer
- **NAT Gateway**: `nat_gw3` - Connected to Load Balancer

**Private A Subnet:**
- **ECS Fargate** - Containerized API service (receives traffic from Load Balancer)
- **X-Ray Daemon** - Collects traces from ECS Fargate
- **Security Group**: `sg4` - Controls traffic to ECS Fargate
- **NAT Gateway**: `nat_gw4` - Allows ECS Fargate to access internet

**DB Subnet - Private:**
- **ElastiCache (Redis) Replica** - Standby cache instance
- **RDS Replica** - Standby database instance (replicated from primary)
- **Security Group**: `sg6` - Controls traffic to ElastiCache and RDS replicas

**Public B Subnet:**
- Empty (reserved for future use)

**Storage & Compute:**
- **S3 Frontend Standby** - Standby frontend bucket (receives traffic from CloudFront, sends logs to Observability)
- **ECR** - Container registry (receives images from CodeBuild, provides images to ECS Fargate)
- **CodeBuild** - Builds and pushes Docker images to ECR
- **Secrets Manager** - Stores database credentials (provides credentials to ECS Fargate)

**Observability:**
- **X-Ray** - Receives traces from X-Ray Daemon
- **Observability Block** - Aggregates logs from S3 Frontend Standby and logs/metrics from ECS Fargate
- **cloudwatch_dashboard2** - Visualizes metrics, receives alarms from SNS
- **Grafana** - Advanced metrics visualization and dashboards
- **Uptime Kuma** - Uptime monitoring and status page for service availability
- **SNS** - Sends alarms to CloudWatch Dashboard, Slack, and Email

#### External Integrations
- **Slack** - Receives notifications/alarms from SNS in both regions
- **Email** - Receives notifications/alarms from SNS in both regions


## AWS Components Explanation

### Global and Edge
- Route 53: Authoritative DNS, health-based routing to active region. Can shift traffic during failover.
- AWS WAF: Layer‑7 protection against common web exploits; rules applied at CloudFront.
- CloudFront: CDN terminating TLS close to users, caching static assets from S3 and proxying dynamic requests to ALB. Also central place for access logs.

### Networking
- **VPC**: Isolated network per region (`default` VPC in each region). Public subnets host Load Balancers and NAT Gateways; private subnets host ECS tasks and data stores.
- **Internet Gateway (IGW)**: 
  - `ecs_vpc_igw` in primary region (`us-east-1`) - Enables internet connectivity for the VPC
  - `ecs_vpc_igw2` in standby region (`eu-north-1`) - Enables internet connectivity for the VPC
- **NAT Gateway**: Allows instances/tasks in private subnets to access the internet for egress (e.g., pulling container images, external APIs) while remaining non-addressable from the internet:
  - `nat_gw2` in primary region's Private A Subnet
  - `nat_gw3` in standby region's Public A Subnet (connected to Load Balancer)
  - `nat_gw4` in standby region's Private A Subnet
- **Security Groups**: Stateful firewalls controlling traffic:
  - `sg` - Security group for Load Balancer in primary region (Public A Subnet)
  - `sg2` - Security group for Load Balancer in standby region (Public A Subnet)
  - `sg3` - Security group for ECS Fargate in primary region (Private A Subnet)
  - `sg4` - Security group for ECS Fargate in standby region (Private A Subnet)
  - `sg5` - Security group for ElastiCache and RDS in primary region (DB Subnet-Private)
  - `sg6` - Security group for ElastiCache and RDS replicas in standby region (DB Subnet-Private)
- **Application Load Balancer**: Located in Public A Subnet of each region. Receives HTTP traffic from CloudFront, routes to ECS Fargate services; health checks used by Route 53 for regional health monitoring and failover.

### Compute and Containers
- ECS Fargate: Serverless containers running the API. Tasks are deployed in private subnets, scaled by request load.
- ECR: Private container registry storing versioned application images used by ECS.
- CodeBuild/CI: Builds Docker images from the repository, pushes to ECR, and triggers ECS service deployments.

#### ECS Fargate vs Serverless (Lambda) Decision

**Why ECS Fargate was chosen:**

This workload is a traditional REST API backend (Node.js/Express) that requires:
- **Long-running connections**: The API maintains persistent database connections (PostgreSQL via Prisma) and Redis connections that benefit from connection pooling. Lambda's cold starts and connection limits would degrade performance.
- **Stateful session handling**: While the application is stateless, it benefits from warm containers that maintain connection pools and cached configurations.
- **Predictable traffic patterns**: The application serves consistent request volumes rather than sporadic bursts, making container-based scaling more cost-effective than pay-per-invocation.
- **Container portability**: Docker-based deployment allows for consistent local development, testing, and production environments.
- **Multi-region deployment**: ECS Fargate provides better control over regional failover and cross-region replication strategies compared to Lambda's regional limitations.

**Trade-off Comparison:**

| Aspect | ECS Fargate | AWS Lambda (Serverless) |
|--------|-------------|------------------------|
| **Scalability** | Excellent - Auto-scales containers based on CPU/memory metrics. Can handle sustained high traffic. | Excellent - Scales automatically to thousands of concurrent invocations. Better for unpredictable spikes. |
| **Cost** | Pay for running containers (CPU/memory allocation). More cost-effective for steady-state workloads. | Pay per invocation + execution time. More cost-effective for low/irregular traffic. Can be expensive at scale. |
| **Security** | Strong - Containers run in private subnets with VPC isolation. Full control over network security groups. | Strong - Runs in managed VPC with security groups. Less control over underlying infrastructure. |
| **Complexity** | Moderate - Requires container orchestration, task definitions, service configuration. More infrastructure to manage. | Lower - Function code only, no container management. Simpler deployment but requires event-driven architecture. |
| **Cold Start Performance** | Minimal - Containers stay warm during active periods. Fast response times. | Variable - Cold starts can add 1-3 seconds latency. Provisioned concurrency can mitigate but adds cost. |
| **Connection Management** | Excellent - Long-lived connections, connection pooling, persistent database connections. | Challenging - Stateless by design. Requires connection pooling libraries and may hit connection limits. |
| **Execution Time Limits** | None - Containers run until stopped. Suitable for long-running processes. | 15 minutes max - Not suitable for long-running operations or streaming workloads. |
| **Multi-region Deployment** | Excellent - Full control over regional deployment, failover strategies, and cross-region replication. | Good - Can deploy to multiple regions but requires separate function configurations per region. |
| **Development Experience** | Good - Standard Docker workflow, easy local testing with docker-compose. | Good - Simple function code, but requires AWS-specific tooling and testing frameworks. |
| **Workload Type Fit** | **Best for**: REST APIs, web services, microservices with persistent connections, predictable traffic. | **Best for**: Event-driven functions, API Gateway integrations, scheduled tasks, sporadic workloads. |

**Conclusion:** ECS Fargate is the optimal choice for this REST API workload due to its superior handling of persistent database connections, predictable cost structure for steady-state traffic, and better alignment with traditional web application architecture patterns.

### Data Stores
- Amazon RDS (PostgreSQL): Managed relational database with Multi‑AZ in the primary region (`us-east-1`) and read-replica/standby in the secondary region (`eu-north-1`). Located in DB Subnet-Private with Security Group `sg5` (primary) and `sg6` (standby).
- Amazon ElastiCache (Redis): In‑memory cache for sessions and hot data. Primary instance in `us-east-1` DB Subnet-Private with replica in `eu-north-1` DB Subnet-Private for DR scenarios.
- AWS Secrets Manager: Securely stores database credentials, JWT secrets, and service tokens. ECS Fargate tasks retrieve credentials at runtime to connect to RDS and ElastiCache.


### Storage and Static Content
- Amazon S3 (Frontend): Hosts the SPA static assets served via CloudFront.
- Amazon S3 (Logs): Receives CloudFront/ALB access logs and application logs exports for long-term retention and analytics.

### Observability and Analytics
- **Observability Block**: Central aggregation point that collects logs from S3 Frontend and logs/metrics from ECS Fargate. Present in both regions.
- **Amazon CloudWatch Dashboard**: Visualizes metrics and logs (`cloudwatch_dashboard` in primary, `cloudwatch_dashboard2` in standby). Receives alarms from SNS and displays them.
- **AWS X-Ray**: Distributed tracing service that receives traces from X-Ray Daemon running in Private A Subnet alongside ECS Fargate tasks.
- **X-Ray Daemon**: Runs in Private A Subnet, collects application traces from ECS Fargate and forwards them to X-Ray service.
- **Grafana**: Advanced open-source metrics visualization and dashboarding platform. Provides rich visualization capabilities for metrics collected from CloudWatch and other sources, enabling custom dashboards and advanced analytics.
- **Uptime Kuma**: Self-hosted uptime monitoring and status page service. Monitors service availability, response times, and provides public status pages for service health visibility.
- **Amazon SNS**: Notification channel that receives alarms from CloudWatch Dashboard and distributes them to CloudWatch Dashboard (for visualization), Slack, and Email.
- **External Integrations**: Slack and Email receive notifications/alarms from SNS in both regions.

---

## Data Flows

### 1) User Request Flow (User -> App -> Data)
1. **Users** initiate requests through browsers
2. **Route 53** resolves DNS and routes traffic to the appropriate region (primary or standby)
3. **WAF** (one per region) filters malicious traffic before it reaches CloudFront
4. **CloudFront** (one per region):
   - Serves cached static assets directly from **S3 Frontend** bucket
   - Forwards dynamic requests to the **Load Balancer** in the region
5. **Load Balancer** (in Public A Subnet) distributes HTTP traffic to **ECS Fargate** tasks
6. **ECS Fargate** (in Private A Subnet):
   - Retrieves database credentials from **Secrets Manager**
   - Reads/writes persistent data to **RDS** (in DB Subnet-Private)
   - Retrieves cached data from **ElastiCache (Redis)** (in DB Subnet-Private)
7. **X-Ray Daemon** (in Private A Subnet) collects traces from ECS Fargate and sends to **X-Ray**

### 2) Deployment Flow (CI/CD)
1. Source code is pushed to repository, triggering **CodeBuild**
2. **CodeBuild** builds Docker images and pushes them to **ECR** (Elastic Container Registry)
3. **ECS Fargate** services in both regions pull the latest images from **ECR**
4. ECS performs rolling updates of tasks behind the Load Balancer
5. **Secrets Manager** provides database credentials to ECS Fargate tasks at runtime

### 3) Logging, Metrics, and Alerts Flow
1. **S3 Frontend** sends access logs to **Observability** block
2. **ECS Fargate** sends logs and metrics to **Observability** block
3. **CloudFront** sends access logs to S3 bucket (primary) or queries logs to S3 standby bucket
4. **Observability** block aggregates all logs and metrics
5. **CloudWatch Dashboard** (`cloudwatch_dashboard` in primary, `cloudwatch_dashboard2` in standby) visualizes metrics and logs
6. **Grafana** queries metrics from CloudWatch and Observability block for advanced visualization and custom dashboards
7. **Uptime Kuma** monitors service endpoints and tracks availability metrics
8. **CloudWatch Dashboard** generates alarms and sends them to **SNS**
9. **SNS** distributes alarms to:
   - **CloudWatch Dashboard** (for visualization)
   - **Email** (external notification)

### 4) Data Replication Flow (Cross-Region)
1. **RDS Primary** in `us-east-1` replicates to **RDS Replica** in `eu-north-1`
2. **ElastiCache (Redis) Primary** in `us-east-1` replicates to **ElastiCache Replica** in `eu-north-1`
3. This ensures data consistency and enables quick failover to the standby region

---

## High Availability and Disaster Recovery
- Primary region serves traffic; standby region is provisioned and ready.
- Route 53 health checks can fail over ALB targets to the standby region.
- Stateless API containers are redeployed quickly; stateful services use managed multi‑AZ (RDS) and read‑replica/standby strategies.
- Data backups and cross‑region replication policies ensure RPO/RTO targets are met.
- Infrastructure is segmented by security groups and subnets; no data store is directly internet‑accessible.

---

## Notes for Developers
- Frontend (S3 + CloudFront) is decoupled from the API (ECS). Keep API stateless.
- Use Secrets Manager for all sensitive configuration; avoid embedding secrets in images or environment files.
- Prefer Redis for ephemeral/session data; RDS for durable system-of-record data.


