# ============================================================================
# ALB Module - Main Resources
# ============================================================================
# This module creates an Application Load Balancer with HTTPS support,
# target groups for web and API services, security groups, and listeners.
# ============================================================================

# Data source to get VPC CIDR
data "aws_vpc" "main" {
  id = var.vpc_id
}

# Security Group for ALB
resource "aws_security_group" "alb" {
  name        = "${var.alb_name}-sg"
  description = "Security group for Application Load Balancer ${var.alb_name}"
  vpc_id      = var.vpc_id

  # Allow inbound HTTP traffic
  ingress {
    description = "Allow HTTP from anywhere"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Allow inbound HTTPS traffic
  ingress {
    description = "Allow HTTPS from anywhere"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Allow outbound to ECS services (web and API ports) within VPC
  # Using VPC CIDR to avoid circular dependency with ECS security group
  egress {
    description = "Allow outbound to web service"
    from_port   = var.web_target_port
    to_port     = var.web_target_port
    protocol    = "tcp"
    cidr_blocks = [data.aws_vpc.main.cidr_block]
  }

  egress {
    description = "Allow outbound to API service"
    from_port   = var.api_target_port
    to_port     = var.api_target_port
    protocol    = "tcp"
    cidr_blocks = [data.aws_vpc.main.cidr_block]
  }

  tags = merge(
    var.tags,
    {
      Name        = "${var.alb_name}-sg"
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  )
}

# Application Load Balancer
resource "aws_lb" "main" {
  name               = var.alb_name
  internal           = var.alb_internal
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = var.public_subnets

  enable_deletion_protection       = var.alb_enable_deletion_protection
  enable_cross_zone_load_balancing = var.alb_enable_cross_zone_load_balancing
  enable_http2                     = var.alb_enable_http2
  idle_timeout                     = var.alb_idle_timeout

  dynamic "access_logs" {
    for_each = var.enable_access_logs && var.access_logs_bucket != null ? [1] : []
    content {
      bucket  = var.access_logs_bucket
      prefix  = var.access_logs_prefix != null ? var.access_logs_prefix : "${var.project_name}-${var.environment}-alb-logs/"
      enabled = true
    }
  }

  tags = merge(
    var.tags,
    {
      Name        = var.alb_name
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  )
}

# Target Group for Web Service
resource "aws_lb_target_group" "web" {
  name        = "tpd-${var.environment}-web-tg"
  port        = var.web_target_port
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "ip"

  health_check {
    enabled             = true
    healthy_threshold   = var.health_check_healthy_threshold
    unhealthy_threshold = var.health_check_unhealthy_threshold
    timeout             = var.health_check_timeout
    interval            = var.health_check_interval
    path                = var.health_check_path_web
    matcher             = "200"
    protocol            = "HTTP"
    port                = "traffic-port"
  }

  deregistration_delay = var.deregistration_delay

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-web-tg"
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  )
}

# Target Group for API Service
resource "aws_lb_target_group" "api" {
  name        = "tpd-${var.environment}-api-tg"
  port        = var.api_target_port
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "ip"

  health_check {
    enabled             = true
    healthy_threshold   = var.health_check_healthy_threshold
    unhealthy_threshold = var.health_check_unhealthy_threshold
    timeout             = var.health_check_timeout
    interval            = var.health_check_interval
    path                = var.health_check_path_api
    matcher             = "200"
    protocol            = "HTTP"
    port                = "traffic-port"
  }

  deregistration_delay = var.deregistration_delay

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-api-tg"
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  )
}

# HTTP Listener (port 80) - Redirect to HTTPS
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }

  tags = merge(
    var.tags,
    {
      Name        = "${var.alb_name}-http-listener"
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  )
}

# HTTPS Listener (port 443) - Forward to target groups
resource "aws_lb_listener" "https" {
  count = var.acm_certificate_arn != null ? 1 : 0

  load_balancer_arn = aws_lb.main.arn
  port              = "443"
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = var.acm_certificate_arn

  # Default action: forward to web target group
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web.arn
  }

  tags = merge(
    var.tags,
    {
      Name        = "${var.alb_name}-https-listener"
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  )
}

# Listener Rule: /api/* → API target group
resource "aws_lb_listener_rule" "api" {
  count = var.acm_certificate_arn != null ? 1 : 0

  listener_arn = aws_lb_listener.https[0].arn
  priority     = 100

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.api.arn
  }

  condition {
    path_pattern {
      values = ["/api/*"]
    }
  }

  tags = merge(
    var.tags,
    {
      Name        = "${var.alb_name}-api-rule"
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  )
}

