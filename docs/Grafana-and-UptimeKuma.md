# Grafana Cloud and Uptime Kuma

This document explains how Grafana Cloud and Uptime Kuma are used for monitoring and visualization in the TeamProjectDashboard infrastructure.

---

## Overview

- **Grafana Cloud**: Cloud-hosted Grafana service for advanced metrics visualization and custom dashboards
- **Uptime Kuma**: Self-hosted uptime monitoring tool running locally for service availability tracking

Both tools integrate with AWS CloudWatch to provide enhanced observability beyond the standard CloudWatch dashboards.

---

## Grafana Cloud

### Setup

Grafana Cloud is configured with CloudWatch as a data source to visualize metrics from:
- ECS Fargate (CPU, Memory)
- RDS PostgreSQL (Connections, CPU)
- ElastiCache Redis (Memory usage)
- Application Load Balancer (Request counts, Response times)

**Configuration:**
- CloudWatch data source connected to `us-east-1` and `eu-north-1` regions
- IAM user with read-only CloudWatch permissions
- Custom dashboards for infrastructure and application metrics

### Dashboards

**Image Placeholder:**
<!-- TODO: Add screenshot of Infrastructure Overview Dashboard -->
![Grafana Infrastructure Dashboard](../images/Grafana-1.png)

**Image Placeholder:**
<!-- TODO: Add screenshot of Application Performance Dashboard -->
![Grafana Application Dashboard](../images/Grafana-2.png)


**Image Placeholder:**
<!-- TODO: Add screenshot of Multi-Region Comparison Dashboard -->
![Grafana Multi-Region Dashboard](../images/Grafana-3.png)

**Image Placeholder:**
<!-- TODO: Add screenshot of Multi-Region Comparison Dashboard -->
![Grafana Multi-Region Dashboard](../images/Grafana-4.png)



**Image Placeholder:**
<!-- TODO: Add screenshot of Multi-Region Comparison Dashboard -->
![Grafana Multi-Region Dashboard](../images/Grafana-5.png)


**Image Placeholder:**
<!-- TODO: Add screenshot of Multi-Region Comparison Dashboard -->
![Grafana Multi-Region Dashboard](../images/Grafana-6.png)


---

## Uptime Kuma

### Setup

Uptime Kuma is running locally (self-hosted) and monitors the following endpoints:

- **Frontend (CloudFront)**: `https://lerdi.devops.konitron.com`
- **API Health Endpoint**: `https://lerdi.devops.konitron.com/api/health`


**Configuration:**
- Running locally via Docker
- Monitors check endpoints every 30-60 seconds
- Public status page available for service transparency

### Dashboards

**Image Placeholder:**
<!-- TODO: Add screenshot of Uptime Kuma main dashboard -->
![Uptime Kuma Dashboard](../images/Uptime-cuma1.png)


**Image Placeholder:**
<!-- TODO: Add screenshot of Uptime Kuma main dashboard -->
![Uptime Kuma Dashboard](../images/Uptime-cuma2.png)

**Image Placeholder:**
<!-- TODO: Add screenshot of Uptime Kuma main dashboard -->
![Uptime Kuma Dashboard](../images/Uptime-cuma3.png)

**Image Placeholder:**
<!-- TODO: Add screenshot of Uptime Kuma main dashboard -->
![Uptime Kuma Dashboard](../images/Uptime-cuma4.png)

**Image Placeholder:**
<!-- TODO: Add screenshot of Uptime Kuma main dashboard -->
![Uptime Kuma Dashboard](../images/Uptime-cuma5.png)


---

## Video Walkthrough

**Project Demo Video:**

<video width="800" controls>
  <source src="../images/Project_Video.mov" type="video/quicktime">
  Your browser does not support the video tag.
</video>

[Download Video](../images/Project_Video.mov)

---

## Integration

Both tools complement AWS CloudWatch:

- **Grafana Cloud**: Advanced visualization and custom dashboards from CloudWatch metrics
- **Uptime Kuma**: Active endpoint monitoring and public status pages
- **CloudWatch**: Native AWS metrics collection and alerting

Together, they provide comprehensive observability for the infrastructure.

---

*Last Updated: Based on current infrastructure configuration*
