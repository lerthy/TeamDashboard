# AWS Well-Architected Framework Evaluation

This document evaluates the TeamProjectDashboard architecture against all six pillars of the AWS Well-Architected Framework. All assessments are based solely on evidence found in the repository's code, configuration files, infrastructure definitions, and documentation.

---

## Operational Excellence

### Design Decisions

1. **Infrastructure as Code (Terraform)**: All infrastructure is defined declaratively using Terraform with modular architecture
2. **Automated CI/CD Pipelines**: CodePipeline with CodeBuild for infrastructure and application deployment
3. **Comprehensive Observability**: CloudWatch dashboards, alarms, X-Ray tracing, and SNS notifications
4. **Operational Runbooks**: Documented procedures for deployment, rollback, recovery, and scaling
5. **Multi-Region Deployment Support**: Terraform configuration supports deployment to multiple regions with separate state management
6. **Automated Database Migrations**: Application runs Prisma migrations on startup when configured
7. **Health Checks**: Multiple layers of health monitoring (ECS task, ALB target group, Route 53)

### Evidence

**Infrastructure as Code:**
- Terraform configuration in `ops/iac/` with modular structure (`modules/network/`, `modules/compute/`, `modules/data/`, `modules/edge/`, `modules/observability/`)
- Backend state management with S3 and DynamoDB locking (`ops/iac/backend.tf`, `ops/iac/backend-config.hcl`)
- Provider configuration with retry logic and default tags (`ops/iac/main.tf:9-41`)

**CI/CD Automation:**
- Three CodePipeline definitions: Infrastructure, Frontend, and Backend (`ops/cicd/main.tf`)
- Buildspec files for each component (`ops/iac/buildspecs-infra/`, `packages/web/buildspecs-web/`, `packages/api/buildspecs-api/`)
- Automated Terraform execution with security scanning (Checkov, TFLint) in buildspecs
- Health check validation in deployment pipeline (`packages/api/buildspecs-api/health-check.yml`)

**Observability:**
- CloudWatch dashboard with ECS, ALB, RDS, and ElastiCache metrics (`ops/iac/modules/observability/main.tf:53-171`)
- Comprehensive alarm definitions for CPU, memory, error rates, and resource thresholds (`ops/iac/modules/observability/main.tf:177-474`)
- X-Ray distributed tracing integrated in application (`packages/api/src/server.js:5-6, 69-75, 87, 119`)
- SNS topic for alarm notifications with email subscriptions (`ops/iac/modules/observability/main.tf:19-37`)
- CloudWatch log groups with configurable retention (`ops/iac/modules/compute/main.tf:204-217`)

**Operational Documentation:**
- Complete runbook with deployment, rollback, recovery, and scaling procedures (`docs/RUNBOOK.md`)
- Architecture documentation with logical and physical diagrams (`docs/architecture.md`)
- Multi-region deployment guide (`docs/Multi-Region.md`)
- Trade-off analysis document (`docs/Trade-offs.md`)

**Multi-Region Support:**
- Region-specific backend configurations (`ops/iac/backend-config-eu-north-1.hcl`)
- Conditional resource creation based on primary/secondary region (`ops/iac/main.tf:72, 163-164, 176`)
- Region-specific variable files (`ops/iac/terraform-ap-southeast-1.tfvars`)
- Scripts for copying secrets between regions (`ops/iac/scripts/copy-secrets-to-region.sh` referenced in Multi-Region.md)

**Automated Migrations:**
- Environment variable `RUN_MIGRATIONS_ON_STARTUP` controls migration execution (`packages/api/src/server.js:17-26`)
- Prisma migration command executed on container startup (`packages/api/src/server.js:20`)

**Health Checks:**
- ECS task health check using HTTP endpoint (`ops/iac/modules/compute/main.tf:339-345`)
- ALB target group health checks configured (`ops/iac/modules/alb/main.tf` - health check path configurable)
- Application health endpoint at `/health` (`packages/api/src/server.js:106-108`)

### Rationale

**Infrastructure as Code** enables version control, repeatable deployments, and reduces human error. The modular structure promotes reusability and maintainability. Terraform's state management with S3 and DynamoDB ensures safe concurrent operations and state consistency.

**CI/CD Pipelines** automate the deployment process, reducing manual intervention and enabling faster iteration cycles. Security scanning in the infrastructure pipeline (Checkov, TFLint) catches misconfigurations before deployment.

**Comprehensive Observability** provides visibility into system health, enabling proactive issue detection and faster incident resolution. X-Ray tracing helps identify performance bottlenecks and distributed system issues.

**Operational Runbooks** document procedures for common operational tasks, reducing dependency on tribal knowledge and enabling faster response during incidents.

**Multi-Region Support** provides disaster recovery capabilities and allows for geographic distribution of workloads.

**Automated Migrations** ensure database schema consistency across environments without manual intervention.

**Health Checks** at multiple layers (container, load balancer, DNS) enable automatic failure detection and traffic routing.

### Trade-offs

- **Terraform Complexity**: Modular structure increases initial setup complexity but improves long-term maintainability
- **CI/CD Pipeline Overhead**: Multiple pipelines require more initial configuration but provide better separation of concerns
- **Observability Cost**: CloudWatch, X-Ray, and SNS services add operational costs but are essential for production operations
- **Multi-Region State Management**: Separate state files per region require careful management but enable independent regional operations
- **Automated Migrations Risk**: Running migrations on startup could cause startup failures, but ensures schema consistency

### Impact Summary

These operational excellence practices collectively enable:
- **Rapid and Safe Deployments**: Automated pipelines with validation reduce deployment time and errors
- **Proactive Issue Detection**: Comprehensive monitoring and alerting surface issues before they impact users
- **Operational Resilience**: Documented procedures and multi-region support enable quick recovery from incidents
- **Scalable Operations**: Infrastructure as Code and modular design support growth without proportional operational overhead

---

## Security

### Design Decisions

1. **Web Application Firewall (WAF)**: AWS WAFv2 with managed rule sets protecting CloudFront distributions
2. **Secrets Management**: AWS Secrets Manager for database credentials and JWT secrets
3. **Encryption at Rest**: RDS, ElastiCache, ECR, and S3 buckets encrypted
4. **Encryption in Transit**: TLS for all external communications, Redis TLS support
5. **Network Isolation**: Private subnets for compute and data layers, security groups with least privilege
6. **IAM Least Privilege**: Separate roles for ECS task execution and task runtime with scoped permissions
7. **No Public Data Access**: RDS and ElastiCache in private subnets, not publicly accessible
8. **Container Image Security**: ECR image scanning on push, lifecycle policies for untagged images

### Evidence

**WAF Protection:**
- WAFv2 WebACL with managed rule sets: Common Rule Set, Known Bad Inputs, Linux/Unix Rules (`ops/iac/modules/edge/waf/main.tf:11-40`)
- Optional Bot Control rule set (`ops/iac/modules/edge/waf/main.tf:35-40`)
- WAF associated with CloudFront distributions (`ops/iac/modules/edge/cloudfront/main.tf` - WAF ARN reference)
- Conditional WAF creation (only in us-east-1 for CloudFront scope) (`ops/iac/modules/edge/main.tf` - conditional logic)

**Secrets Management:**
- Database username and password stored in Secrets Manager (`ops/iac/modules/data/main.tf:20-34`)
- JWT secret stored in Secrets Manager (`ops/iac/modules/data/main.tf:36-39`)
- ECS tasks retrieve secrets at runtime via IAM role permissions (`ops/iac/modules/compute/main.tf:56-76, 108-128, 311-328`)
- Secrets referenced by ARN in IAM policies, not embedded in code (`ops/iac/modules/compute/main.tf:69-72, 121-124`)

**Encryption at Rest:**
- RDS storage encryption enabled (`ops/iac/modules/data/main.tf:114`)
- ElastiCache encryption at rest enabled (`ops/iac/modules/data/main.tf:211`)
- ECR repository encryption (KMS or AES256) (`ops/iac/modules/ecr/main.tf:18-21`)
- S3 bucket encryption for backups and artifacts (`ops/iac/modules/data/rds_backup_replication.tf:34-44`, `ops/cicd/main.tf:17-25`)

**Encryption in Transit:**
- CloudFront HTTPS-only with TLS 1.2+ (`ops/iac/modules/edge/cloudfront/main.tf:223-224`)
- ALB SSL policy TLS 1.3/1.2 (`ops/iac/modules/alb/main.tf:156`)
- ElastiCache transit encryption enabled (`ops/iac/modules/data/main.tf:212`)
- Redis connection uses `rediss://` (TLS) when encryption enabled (`ops/iac/modules/compute/main.tf:298-299`)

**Network Isolation:**
- ECS tasks in private subnets (`ops/iac/modules/compute/main.tf:403`)
- RDS in private subnets via DB subnet group (`ops/iac/modules/data/main.tf:60-70, 120`)
- ElastiCache in private subnets via cache subnet group (`ops/iac/modules/data/main.tf:152-162, 208`)
- RDS `publicly_accessible = false` (`ops/iac/modules/data/main.tf:124`)
- Security groups restrict access: ECS only from ALB, RDS/Redis only from ECS (`ops/iac/modules/compute/main.tf:163-187`, `ops/iac/modules/data/main.tf:73-100, 165-192`)

**IAM Least Privilege:**
- Separate ECS task execution role (for pulling images, writing logs) (`ops/iac/modules/compute/main.tf:22-76`)
- Separate ECS task role (for application runtime) (`ops/iac/modules/compute/main.tf:80-150`)
- Secrets Manager access scoped to specific secret ARNs (`ops/iac/modules/compute/main.tf:69-72, 121-124`)
- X-Ray permissions scoped to tracing operations only (`ops/iac/modules/compute/main.tf:131-149`)
- CodeBuild role with specific permissions for build/deploy operations (`ops/cicd/iam.tf:133-1006`)

**Container Image Security:**
- ECR image scanning on push enabled (`ops/iac/modules/ecr/main.tf:14-16`)
- Lifecycle policy expires untagged images (`ops/iac/modules/ecr/main.tf:34-54`)
- ECR repository policy denies public access (`ops/iac/modules/ecr/main.tf:98-112`)

**Application Security:**
- JWT-based authentication middleware (`packages/api/src/middleware/auth.js`)
- Token verification and user validation (`packages/api/src/middleware/auth.js:4-35`)
- CORS configuration with origin restrictions (`packages/api/src/server.js:49-66, 78-83`)

### Rationale

**WAF** provides layer-7 protection against common web exploits (SQL injection, XSS, etc.) before traffic reaches the application, reducing attack surface and protecting application capacity.

**Secrets Manager** centralizes credential management, enables automatic rotation, and prevents secrets from being embedded in code or container images. IAM integration ensures only authorized services can access secrets.

**Encryption at Rest** protects data from unauthorized access if storage is compromised. Using AWS-managed encryption keys (or customer KMS keys) ensures compliance with security standards.

**Encryption in Transit** protects data as it moves between services and clients, preventing man-in-the-middle attacks and ensuring data confidentiality.

**Network Isolation** follows defense-in-depth principles. Private subnets prevent direct internet access to data stores, and security groups enforce least-privilege network access.

**IAM Least Privilege** minimizes blast radius if credentials are compromised. Separate roles for different functions (task execution vs. runtime) follow the principle of least privilege.

**No Public Data Access** ensures databases and caches are not exposed to the internet, reducing attack surface significantly.

**Container Image Security** prevents vulnerable images from being deployed and reduces storage costs by removing unused images.

### Trade-offs

- **WAF Cost**: WAF charges per request, adding operational cost but providing essential protection
- **Secrets Manager Cost**: Per-secret pricing adds cost, but provides security and operational benefits
- **Encryption Overhead**: TLS adds minimal latency but is essential for security compliance
- **Private Subnet Complexity**: NAT Gateways required for outbound access add cost and complexity but are necessary for security
- **IAM Role Proliferation**: Multiple roles increase management overhead but improve security isolation

### Impact Summary

These security practices collectively provide:
- **Defense in Depth**: Multiple layers of security (WAF, network isolation, encryption, IAM) protect against various attack vectors
- **Compliance Readiness**: Encryption, secrets management, and audit logging support compliance requirements
- **Reduced Attack Surface**: Private subnets, security groups, and WAF minimize exposed attack vectors
- **Credential Protection**: Secrets Manager prevents credential leakage and enables rotation
- **Container Security**: Image scanning and lifecycle policies prevent vulnerable images from being deployed

---

## Reliability

### Design Decisions

1. **Multi-Region Active/Standby**: Primary region (us-east-1) with warm standby (eu-north-1)
2. **Automated Backups**: RDS automated backups with cross-region replication
3. **ElastiCache Snapshots**: Automated snapshots with cross-region replication
4. **Multi-AZ Support**: RDS Multi-AZ deployment option available
5. **Health Checks**: Multiple layers (ECS task, ALB target group, Route 53)
6. **Stateless Application Design**: ECS Fargate containers are stateless
7. **Connection Pooling**: Prisma ORM provides database connection pooling
8. **Graceful Shutdown**: Application handles SIGTERM/SIGINT for clean shutdown
9. **Automatic Failover**: Route 53 health checks enable regional failover
10. **Container Health Checks**: ECS task definitions include health check commands

### Evidence

**Multi-Region Architecture:**
- Primary and secondary region variables (`ops/iac/variables.tf:10-20`)
- Conditional resource creation based on region (`ops/iac/main.tf:72, 163-164, 176`)
- Secondary region desired count configurable (typically 1 for warm standby) (`ops/iac/variables.tf:28-32`)
- Route 53 failover routing configuration (`ops/iac/modules/edge/main.tf:266-273`, `docs/architecture.md:208-209`)

**Automated Backups:**
- RDS backup retention period configurable (default 7 days) (`ops/iac/variables.tf:264-268`)
- Cross-region backup replication enabled (`ops/iac/modules/data/rds_backup_replication.tf`, `ops/iac/variables.tf:323-327`)
- Backup window and maintenance window configurable (`ops/iac/variables.tf:270-280`)
- Copy tags to snapshot enabled (`ops/iac/modules/data/main.tf:132`)

**ElastiCache Snapshots:**
- Snapshot retention limit configurable (`ops/iac/variables.tf:317-321`)
- Cross-region snapshot replication enabled (`ops/iac/modules/data/elasticache_backup.tf`, `ops/iac/variables.tf:329-333`)
- Snapshot window configured (`ops/iac/modules/data/main.tf:219`)

**Multi-AZ Support:**
- RDS Multi-AZ deployment option (`ops/iac/variables.tf:246-250`, `ops/iac/modules/data/main.tf:123`)
- ElastiCache automatic failover when multiple nodes (`ops/iac/modules/data/main.tf:214-215`)

**Health Checks:**
- ECS task health check using HTTP endpoint (`ops/iac/modules/compute/main.tf:339-345`)
- ALB target group health checks (`ops/iac/modules/alb/main.tf` - health check configuration)
- Application health endpoint (`packages/api/src/server.js:106-108`)
- Route 53 health checks for failover (`docs/architecture.md:208-209`)

**Stateless Design:**
- ECS Fargate containers with no persistent local storage (`ops/iac/modules/compute/main.tf:246-388`)
- External data stores (RDS, ElastiCache) for state (`ops/iac/modules/data/main.tf`)
- Session data in Redis, not container-local (`packages/api/src/config/redis.js`)

**Connection Pooling:**
- Prisma ORM with connection pooling (`packages/api/package.json:17-18`, `packages/api/src/config/database.js`)
- Database connections managed by Prisma client

**Graceful Shutdown:**
- SIGTERM and SIGINT handlers (`packages/api/src/server.js:122-134`)
- Database and Redis connections closed on shutdown (`packages/api/src/server.js:124-129`)

**Automatic Failover:**
- Route 53 health-based routing (`docs/architecture.md:208-209`)
- Primary and standby ALB endpoints configured (`ops/iac/modules/edge/main.tf:267-272`)

**Container Health Checks:**
- ECS task health check command (`ops/iac/modules/compute/main.tf:339-345`)
- Health check interval, timeout, retries, and start period configured

### Rationale

**Multi-Region Active/Standby** provides disaster recovery capability. If the primary region fails, Route 53 can route traffic to the standby region. Warm standby (minimal resources in secondary) balances cost and recovery time.

**Automated Backups** ensure data can be restored to a point in time. Cross-region replication protects against regional disasters and enables faster recovery in the standby region.

**ElastiCache Snapshots** preserve cache state for recovery, though cache is typically rebuilt from database on failover.

**Multi-AZ Support** protects against single Availability Zone failures within a region, providing high availability for RDS.

**Health Checks** at multiple layers enable automatic detection and remediation of failures. ECS replaces unhealthy tasks, ALB routes away from unhealthy targets, and Route 53 can failover to standby region.

**Stateless Application Design** allows containers to be replaced without data loss. All state is externalized to RDS and ElastiCache, enabling horizontal scaling and easy recovery.

**Connection Pooling** improves database connection efficiency and resilience to connection failures.

**Graceful Shutdown** ensures in-flight requests complete and connections close cleanly, preventing data corruption and connection leaks.

**Automatic Failover** minimizes downtime during regional failures by automatically routing traffic to healthy regions.

**Container Health Checks** ensure unhealthy containers are replaced automatically, maintaining service availability.

### Trade-offs

- **Warm Standby Cost**: Maintaining minimal resources in secondary region adds cost but enables faster recovery than cold standby
- **Backup Storage Cost**: Cross-region backup replication increases storage costs but is essential for disaster recovery
- **Multi-AZ Cost**: RDS Multi-AZ approximately doubles database cost but provides high availability
- **Health Check Overhead**: Multiple health checks add minimal load but are essential for reliability
- **Stateless Design Complexity**: Externalizing all state adds complexity but enables scalability and resilience

### Impact Summary

These reliability practices collectively enable:
- **High Availability**: Multi-region, Multi-AZ, and health checks ensure service availability despite failures
- **Disaster Recovery**: Automated backups and cross-region replication enable recovery from regional disasters
- **Automatic Recovery**: Health checks and automatic failover minimize manual intervention during failures
- **Data Durability**: Automated backups with retention ensure data can be restored to any point within retention period
- **Resilient Architecture**: Stateless design and connection pooling enable the system to handle failures gracefully

---

## Performance Efficiency

### Design Decisions

1. **CloudFront CDN**: Global content delivery network for static assets and API acceleration
2. **ElastiCache Redis**: In-memory caching layer for hot data and sessions
3. **ECS Fargate**: Serverless containers with auto-scaling capabilities
4. **Application Load Balancer**: Distributes traffic across multiple ECS tasks
5. **Connection Pooling**: Prisma ORM manages database connection pools
6. **HTTP/2 Support**: ALB and CloudFront support HTTP/2
7. **CloudFront Compression**: Content compression enabled
8. **ALB Cross-Zone Load Balancing**: Distributes traffic across all Availability Zones
9. **Container Insights**: ECS Container Insights enabled for performance monitoring

### Evidence

**CloudFront CDN:**
- CloudFront distribution configured (`ops/iac/modules/edge/cloudfront/main.tf`)
- S3 origin for static frontend assets (`ops/iac/modules/edge/cloudfront/main.tf` - S3 origin configuration)
- ALB origin for dynamic API requests (`ops/iac/modules/edge/cloudfront/main.tf` - ALB origin configuration)
- Caching policies with TTL configuration (`ops/iac/variables.tf:550-566`)
- Compression enabled (`ops/iac/variables.tf:568-572`, `ops/iac/modules/edge/cloudfront/main.tf`)
- Price class configurable (default PriceClass_100 for cost optimization) (`ops/iac/variables.tf:490-498`)

**ElastiCache Redis:**
- Redis cluster for caching (`ops/iac/modules/data/main.tf:195-229`)
- Redis engine version 7.0 (`ops/iac/variables.tf:293-297`)
- Redis connection in application (`packages/api/src/config/redis.js`)
- Cache used for sessions and hot data (`docs/architecture.md:36, 266`)

**ECS Fargate:**
- Fargate launch type for serverless containers (`ops/iac/modules/compute/main.tf:248, 399`)
- CPU and memory configurable per task (`ops/iac/variables.tf:155-168`)
- Desired count configurable for scaling (`ops/iac/variables.tf:165-168`)
- Auto-scaling policies can be configured (referenced in runbook) (`docs/RUNBOOK.md:445-454`)

**Application Load Balancer:**
- ALB in public subnets (`ops/iac/modules/alb/main.tf`)
- Target group for API service (`ops/iac/modules/alb/main.tf` - target group configuration)
- Health checks for target health (`ops/iac/modules/alb/main.tf` - health check configuration)
- Cross-zone load balancing enabled (`ops/iac/variables.tf:629-633`, `ops/iac/modules/alb/main.tf`)

**Connection Pooling:**
- Prisma ORM with connection pooling (`packages/api/package.json:17-18`)
- Prisma client manages database connections (`packages/api/src/config/database.js`)

**HTTP/2 Support:**
- ALB HTTP/2 enabled (`ops/iac/variables.tf:623-627`, `ops/iac/modules/alb/main.tf`)
- CloudFront HTTP version configurable (default http2) (`ops/iac/variables.tf:512-520`)

**CloudFront Compression:**
- Compression enabled by default (`ops/iac/variables.tf:568-572`)

**ALB Cross-Zone Load Balancing:**
- Cross-zone load balancing enabled (`ops/iac/variables.tf:629-633`)

**Container Insights:**
- ECS Container Insights enabled (`ops/iac/modules/compute/main.tf:226-229`)

### Rationale

**CloudFront CDN** reduces latency by serving content from edge locations close to users. Caching static assets reduces origin load and improves response times. API acceleration via CloudFront can improve performance for global users.

**ElastiCache Redis** provides sub-millisecond latency for cached data, reducing database load and improving response times for frequently accessed data.

**ECS Fargate** provides serverless container execution with automatic resource management. Auto-scaling capabilities allow the system to handle variable load efficiently.

**Application Load Balancer** distributes traffic across multiple ECS tasks, enabling horizontal scaling and improving availability. Health checks ensure traffic only goes to healthy targets.

**Connection Pooling** reduces database connection overhead by reusing connections, improving performance and reducing database load.

**HTTP/2 Support** enables multiplexing and header compression, improving performance for modern clients.

**CloudFront Compression** reduces bandwidth usage and improves transfer times, especially for text-based content.

**ALB Cross-Zone Load Balancing** ensures even distribution of traffic across all Availability Zones, improving resource utilization.

**Container Insights** provides detailed performance metrics for optimization and troubleshooting.

### Trade-offs

- **CloudFront Cost**: CDN service adds cost but improves user experience and reduces origin load
- **ElastiCache Cost**: Memory-based pricing can be expensive at scale but provides significant performance benefits
- **Fargate Cost**: More expensive than EC2 at scale but reduces operational overhead
- **Cache Invalidation Complexity**: Managing cache invalidation adds complexity but is necessary for data consistency
- **CDN Cache TTL**: Longer TTLs improve performance but may serve stale content

### Impact Summary

These performance efficiency practices collectively enable:
- **Low Latency**: CloudFront CDN and ElastiCache provide sub-second response times for cached content
- **High Throughput**: ALB and ECS Fargate enable horizontal scaling to handle high traffic loads
- **Efficient Resource Utilization**: Connection pooling and cross-zone load balancing optimize resource usage
- **Scalability**: Auto-scaling capabilities allow the system to adapt to variable load
- **Global Performance**: CloudFront edge locations provide low latency for users worldwide

---

## Cost Optimization

### Design Decisions

1. **Warm Standby Strategy**: Secondary region runs minimal resources (1 ECS task) instead of active-active
2. **ECR Lifecycle Policies**: Automatic cleanup of untagged images after configurable period
3. **CloudWatch Log Retention**: Configurable log retention periods to control storage costs
4. **S3 Lifecycle Policies**: Backup retention policies for cost optimization
5. **Right-Sized Resources**: CPU and memory configurable per environment
6. **CloudFront Price Class**: Configurable price class to optimize CDN costs
7. **RDS Storage Auto-Scaling**: Max allocated storage limits prevent unbounded growth
8. **ElastiCache Node Type Selection**: Configurable node types for cost optimization
9. **NAT Gateway Optimization**: NAT Gateways only in required subnets

### Evidence

**Warm Standby Strategy:**
- Secondary region desired count typically 1 (`ops/iac/variables.tf:28-32`)
- Conditional resource creation (primary vs. secondary) (`ops/iac/main.tf:72`)
- Cross-region backup replication instead of active replication (`ops/iac/modules/data/rds_backup_replication.tf`, `ops/iac/modules/data/elasticache_backup.tf`)
- Documentation explicitly mentions cost-optimized warm-standby (`docs/Trade-offs.md:7`, `docs/Multi-Region.md:403`)

**ECR Lifecycle Policies:**
- Lifecycle policy for untagged images (`ops/iac/modules/ecr/main.tf:34-54`)
- Configurable expiration days (default 7) (`ops/iac/variables.tf:193-197`)
- Image retention count configurable (`ops/iac/variables.tf:176-179`)

**CloudWatch Log Retention:**
- Log retention days configurable (`ops/iac/variables.tf:170-173`)
- Applied to ECS log groups (`ops/iac/modules/compute/main.tf:206`)

**S3 Lifecycle Policies:**
- Backup retention policy (7 days) (`ops/iac/modules/data/rds_backup_replication.tf:46-63`)
- ElastiCache snapshot retention (`ops/iac/modules/data/elasticache_backup.tf`)

**Right-Sized Resources:**
- CPU and memory configurable per task (`ops/iac/variables.tf:155-168`)
- RDS instance class configurable (`ops/iac/variables.tf:215-218`)
- ElastiCache node type configurable (`ops/iac/variables.tf:282-285`)

**CloudFront Price Class:**
- Price class configurable (default PriceClass_100) (`ops/iac/variables.tf:490-498`)
- PriceClass_100 includes only North America and Europe for cost savings

**RDS Storage Auto-Scaling:**
- Max allocated storage limits growth (`ops/iac/modules/data/main.tf:112`)
- Prevents unbounded storage costs

**ElastiCache Node Type Selection:**
- Node type configurable (e.g., cache.t3.micro) (`ops/iac/variables.tf:282-285`)
- Number of nodes configurable (default 1) (`ops/iac/variables.tf:287-291`)

**NAT Gateway Optimization:**
- NAT Gateways only in required subnets (`ops/iac/modules/network/main.tf` - conditional NAT creation)
- Private subnets use NAT for outbound access only

### Rationale

**Warm Standby Strategy** balances disaster recovery capability with cost. Running minimal resources in the secondary region (1 ECS task) reduces ongoing costs compared to active-active deployment while still enabling quick failover.

**ECR Lifecycle Policies** automatically remove unused images, reducing storage costs. Untagged images are typically build artifacts that can be safely removed.

**CloudWatch Log Retention** controls log storage costs. Shorter retention periods reduce costs but may limit historical analysis capabilities.

**S3 Lifecycle Policies** automatically delete old backups after retention period, preventing unbounded storage growth.

**Right-Sized Resources** ensure resources match workload requirements. Over-provisioning wastes money, under-provisioning impacts performance.

**CloudFront Price Class** allows cost optimization by limiting edge locations. PriceClass_100 includes only North America and Europe, reducing costs for applications with limited global reach.

**RDS Storage Auto-Scaling** prevents unbounded storage growth while allowing automatic scaling when needed.

**ElastiCache Node Type Selection** allows choosing appropriate instance sizes based on cache requirements.

**NAT Gateway Optimization** minimizes NAT Gateway costs by only creating them where needed.

### Trade-offs

- **Warm Standby Recovery Time**: Minimal resources in secondary region may require scaling up during failover, increasing recovery time compared to active-active
- **Log Retention vs. Analysis**: Shorter retention periods reduce costs but limit historical analysis
- **Backup Retention vs. Recovery**: Shorter backup retention reduces costs but limits recovery options
- **CloudFront Price Class vs. Latency**: Limited edge locations may increase latency for some users
- **Right-Sizing vs. Headroom**: Tight resource sizing may require more frequent scaling adjustments

### Impact Summary

These cost optimization practices collectively enable:
- **Cost-Effective Disaster Recovery**: Warm standby provides DR capability at lower cost than active-active
- **Automated Cost Control**: Lifecycle policies automatically manage storage costs
- **Resource Efficiency**: Right-sized resources and auto-scaling ensure efficient resource utilization
- **Predictable Costs**: Storage limits and retention policies prevent cost surprises
- **Flexible Cost Management**: Configurable options allow cost optimization based on requirements

---

## Sustainability

### Design Decisions

1. **Serverless Containers (ECS Fargate)**: Managed container service with efficient resource utilization
2. **Managed Services**: RDS, ElastiCache, CloudFront reduce operational overhead and improve efficiency
3. **Efficient Caching**: ElastiCache reduces database load and compute requirements
4. **CloudFront CDN**: Reduces data transfer and origin load through edge caching
5. **Auto-Scaling**: Resources scale based on demand, avoiding over-provisioning
6. **Container Insights**: Performance monitoring enables optimization and resource efficiency
7. **Right-Sized Resources**: Configurable resource allocation prevents over-provisioning

### Evidence

**Serverless Containers:**
- ECS Fargate launch type (`ops/iac/modules/compute/main.tf:248, 399`)
- No server management required, AWS manages underlying infrastructure
- Efficient resource utilization through managed service

**Managed Services:**
- RDS managed database service (`ops/iac/modules/data/main.tf:103-145`)
- ElastiCache managed cache service (`ops/iac/modules/data/main.tf:195-229`)
- CloudFront managed CDN (`ops/iac/modules/edge/cloudfront/main.tf`)
- Reduced operational overhead compared to self-managed services

**Efficient Caching:**
- ElastiCache Redis for caching (`ops/iac/modules/data/main.tf:195-229`)
- Reduces database queries and compute load (`docs/architecture.md:36, 266`)
- Sub-millisecond latency reduces need for repeated computations

**CloudFront CDN:**
- Edge caching reduces origin load (`ops/iac/modules/edge/cloudfront/main.tf`)
- Compression reduces data transfer (`ops/iac/variables.tf:568-572`)
- Closer to users reduces network hops and energy consumption

**Auto-Scaling:**
- ECS service desired count configurable (`ops/iac/variables.tf:165-168`)
- Auto-scaling policies referenced in runbook (`docs/RUNBOOK.md:445-454`)
- Resources scale based on demand, avoiding idle resources

**Container Insights:**
- ECS Container Insights enabled (`ops/iac/modules/compute/main.tf:226-229`)
- Performance monitoring enables optimization (`ops/iac/modules/observability/main.tf`)

**Right-Sized Resources:**
- CPU and memory configurable (`ops/iac/variables.tf:155-168`)
- RDS instance class configurable (`ops/iac/variables.tf:215-218`)
- ElastiCache node type configurable (`ops/iac/variables.tf:282-285`)

### Rationale

**Serverless Containers (ECS Fargate)** eliminate the need to manage underlying infrastructure, reducing operational overhead. AWS optimizes the underlying infrastructure for efficiency, and resources are only consumed when containers are running.

**Managed Services** (RDS, ElastiCache, CloudFront) are operated at scale by AWS, which can achieve better resource utilization than individual customers. AWS continuously optimizes these services for efficiency.

**Efficient Caching** reduces the need for repeated database queries and computations, reducing overall compute and database load. This translates to lower energy consumption.

**CloudFront CDN** serves content from edge locations closer to users, reducing network hops and data transfer distances. Caching at the edge reduces origin load and energy consumption.

**Auto-Scaling** ensures resources match demand, avoiding over-provisioning and idle resource consumption. This improves resource utilization efficiency.

**Container Insights** provides visibility into resource utilization, enabling optimization to reduce waste and improve efficiency.

**Right-Sized Resources** prevent over-provisioning, ensuring resources match workload requirements and avoiding unnecessary energy consumption.

### Trade-offs

- **Managed Service Flexibility**: Less control over underlying infrastructure but better efficiency through AWS optimization
- **Caching Complexity**: Managing cache invalidation adds complexity but significantly reduces load
- **Auto-Scaling Latency**: Scaling takes time, may require some headroom for sudden load spikes
- **Right-Sizing vs. Performance**: Tight resource sizing may impact performance during peak loads

### Impact Summary

These sustainability practices collectively enable:
- **Efficient Resource Utilization**: Serverless containers and managed services optimize resource usage
- **Reduced Energy Consumption**: Efficient caching and CDN reduce compute and network load
- **Minimal Waste**: Auto-scaling and right-sizing prevent over-provisioning and idle resources
- **Continuous Optimization**: Monitoring and insights enable ongoing efficiency improvements
- **Operational Efficiency**: Managed services reduce operational overhead and enable focus on application optimization

---

## Summary

The TeamProjectDashboard architecture demonstrates strong alignment with AWS Well-Architected Framework principles across all six pillars:

- **Operational Excellence**: Comprehensive IaC, CI/CD automation, observability, and operational documentation enable efficient operations and rapid iteration.

- **Security**: Defense-in-depth approach with WAF, encryption, network isolation, secrets management, and least-privilege IAM protects against various attack vectors.

- **Reliability**: Multi-region active/standby, automated backups, health checks, and stateless design ensure high availability and disaster recovery capabilities.

- **Performance Efficiency**: CloudFront CDN, ElastiCache, ECS Fargate, ALB, and connection pooling provide low latency and high throughput.

- **Cost Optimization**: Warm standby strategy, lifecycle policies, right-sized resources, and configurable options enable cost-effective operations.

- **Sustainability**: Serverless containers, managed services, efficient caching, and auto-scaling promote resource efficiency and reduced environmental impact.

The architecture makes deliberate trade-offs between cost, complexity, and capabilities, with documentation explicitly acknowledging these decisions. The modular Terraform structure and comprehensive documentation support ongoing optimization and evolution of the architecture.

