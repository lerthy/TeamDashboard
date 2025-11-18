# ============================================================================
# Compute Module - Main Resources
# ============================================================================
# This module creates ECS Fargate cluster, services, task definitions,
# security groups, and IAM roles for API service.
# Note: Web service is deployed to S3/CloudFront, not ECS.
# ============================================================================

# ECS Cluster
resource "aws_ecs_cluster" "main" {
  name = "${var.project_name}-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-cluster"
    }
  )
}

# CloudWatch Log Group for API Service
resource "aws_cloudwatch_log_group" "api" {
  name              = "/aws/app/${var.environment}"
  retention_in_days = var.log_retention_days

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-api-logs"
    }
  )
}

# IAM Role for ECS Task Execution
resource "aws_iam_role" "ecs_task_execution" {
  name = "${var.project_name}-ecs-task-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-ecs-task-execution-role"
    }
  )
}

# Attach AWS managed policy for ECS task execution
resource "aws_iam_role_policy_attachment" "ecs_task_execution" {
  role       = aws_iam_role.ecs_task_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Additional policy for Secrets Manager access
resource "aws_iam_role_policy" "ecs_task_execution_secrets" {
  name = "${var.project_name}-ecs-task-execution-secrets"
  role = aws_iam_role.ecs_task_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      var.db_username_secret_arn != null && var.db_password_secret_arn != null ? [
        {
          Effect = "Allow"
          Action = [
            "secretsmanager:GetSecretValue",
            "secretsmanager:DescribeSecret"
          ]
          Resource = [
            var.db_username_secret_arn,
            var.db_password_secret_arn
          ]
        }
      ] : []
    )
  })
}

# IAM Role for ECS Task (application-specific permissions)
resource "aws_iam_role" "ecs_task" {
  name = "${var.project_name}-ecs-task-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-ecs-task-role"
    }
  )
}

# Security Group for ECS Tasks
resource "aws_security_group" "ecs" {
  name        = "${var.project_name}-ecs-sg"
  description = "Security group for ECS Fargate tasks"
  vpc_id      = var.vpc_id

  # Allow inbound from ALB for API service
  ingress {
    description = "Allow API port from VPC"
    from_port   = 5002
    to_port     = 5002
    protocol    = "tcp"
    cidr_blocks = [data.aws_vpc.main.cidr_block]
  }

  # Allow all outbound traffic
  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-ecs-sg"
    }
  )
}

# Data source to get VPC CIDR
data "aws_vpc" "main" {
  id = var.vpc_id
}

# Target groups are now created in the ALB module
# API target group is referenced via variable: api_target_group_arn

# Task Definition for API Service
resource "aws_ecs_task_definition" "api" {
  family                   = "${var.project_name}-api"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.api_cpu
  memory                   = var.api_memory
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn
  task_role_arn            = aws_iam_role.ecs_task.arn

  depends_on = [
    aws_iam_role.ecs_task_execution,
    aws_iam_role.ecs_task,
  ]

  lifecycle {
    create_before_destroy = true
    # ECS task definitions are immutable - each change creates a new revision
    # The ECS service will automatically use the latest revision created by this resource
    # Using time_sleep and explicit depends_on ensures task definition is available before service references it
  }

  container_definitions = jsonencode([
    {
      name      = "api"
      image     = var.ecr_image_api
      essential = true

      portMappings = [
        {
          containerPort = 5002
          protocol      = "tcp"
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.api.name
          "awslogs-region"        = data.aws_region.current.name
          "awslogs-stream-prefix" = "ecs"
        }
      }

      environment = concat(
        var.cors_origin != null ? [
          {
            name  = "CORS_ORIGIN"
            value = var.cors_origin
          }
        ] : [],
        var.rds_endpoint != null && var.db_name != null ? [
          {
            name  = "DB_HOST"
            value = var.rds_endpoint
          },
          {
            name  = "DB_PORT"
            value = tostring(var.rds_port)
          },
          {
            name  = "DB_NAME"
            value = var.db_name
          }
        ] : [],
        var.redis_endpoint != null ? [
          {
            name  = "REDIS_URL"
            value = "redis://${var.redis_endpoint}:${var.redis_port}"
          }
        ] : [],
        var.jwt_secret != null ? [
          {
            name  = "JWT_SECRET"
            value = var.jwt_secret
          }
        ] : [],
        [
          {
            name  = "JWT_EXPIRES_IN"
            value = var.jwt_expires_in
          },
          {
            name  = "NODE_ENV"
            value = var.node_env
          },
          {
            name  = "PORT"
            value = tostring(var.api_port)
          }
        ]
      )

      secrets = concat(
        var.db_username_secret_arn != null ? [
          {
            name      = "DB_USERNAME"
            valueFrom = "${var.db_username_secret_arn}:username::"
          }
        ] : [],
        var.db_password_secret_arn != null ? [
          {
            name      = "DB_PASSWORD"
            valueFrom = "${var.db_password_secret_arn}:password::"
          }
        ] : []
      )

      healthCheck = {
        command = [
          "CMD-SHELL",
          "node -e \"require('http').get('http://localhost:5002/health', (r) => {process.exit(r.statusCode === 200 ? 0 : 1)})\""
        ]
        interval    = 30
        timeout     = 3
        retries     = 3
        startPeriod = 10
      }
    }
  ])

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-api-task"
    }
  )
}

# Wait for task definition to be fully available before service uses it
# This prevents Terraform from trying to read the task definition before it's ready
resource "time_sleep" "task_definition_available" {
  depends_on = [aws_ecs_task_definition.api]
  create_duration = "10s"
}

# Null resource to trigger task definition recreation when container_definitions change
# This ensures Terraform properly handles container definition updates even if previous revisions were deleted
resource "null_resource" "task_definition_trigger" {
  triggers = {
    container_definitions = sha256(jsonencode([
      for container in jsondecode(aws_ecs_task_definition.api.container_definitions) : {
        name             = container.name
        image            = container.image
        environment      = join(",", [for e in container.environment : jsonencode(e)])
        secrets          = join(",", [for s in container.secrets : jsonencode(s)])
        portMappings     = jsonencode(container.portMappings)
        logConfiguration = jsonencode(container.logConfiguration)
        healthCheck      = jsonencode(container.healthCheck)
      }
    ]))
  }
}

# Data source for current AWS region
data "aws_region" "current" {}

# ECS Service for API
# Use full desired count for primary region, minimal (1) for warm-standby secondary region
locals {
  api_desired_count = var.is_primary_region ? var.api_desired_count : 1
}

resource "aws_ecs_service" "api" {
  name            = "${var.project_name}-api"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.api.arn
  desired_count   = local.api_desired_count
  launch_type     = "FARGATE"

  depends_on = [
    time_sleep.task_definition_available,
    aws_ecs_task_definition.api,
    aws_iam_role_policy_attachment.ecs_task_execution,
    aws_iam_role_policy.ecs_task_execution_secrets,
  ]

  network_configuration {
    subnets          = var.private_subnets
    security_groups  = [aws_security_group.ecs.id]
    assign_public_ip = false
  }

  dynamic "load_balancer" {
    for_each = var.api_target_group_arn != null ? [1] : []
    content {
      target_group_arn = var.api_target_group_arn
      container_name   = "api"
      container_port   = 5002
    }
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-api-service"
    }
  )

  # Enable auto-scaling for warm-standby (secondary region can scale up on failover)
  # ignore_changes for task_definition allows ECS to automatically use latest revision via track_latest
  lifecycle {
    ignore_changes = [desired_count, task_definition]
  }
}

# Auto-scaling configuration for ECS service
resource "aws_appautoscaling_target" "api" {
  max_capacity       = var.is_primary_region ? var.api_desired_count * 4 : var.api_desired_count * 4
  min_capacity       = local.api_desired_count
  resource_id        = "service/${aws_ecs_cluster.main.name}/${aws_ecs_service.api.name}"
  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"
}

# Auto-scaling policy - CPU-based scaling
resource "aws_appautoscaling_policy" "api_cpu" {
  name               = "${var.project_name}-api-cpu-autoscaling"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.api.resource_id
  scalable_dimension = aws_appautoscaling_target.api.scalable_dimension
  service_namespace  = aws_appautoscaling_target.api.service_namespace

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }
    target_value       = 70.0
    scale_in_cooldown  = 300
    scale_out_cooldown = 60
  }
}

# Auto-scaling policy - Memory-based scaling
resource "aws_appautoscaling_policy" "api_memory" {
  name               = "${var.project_name}-api-memory-autoscaling"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.api.resource_id
  scalable_dimension = aws_appautoscaling_target.api.scalable_dimension
  service_namespace  = aws_appautoscaling_target.api.service_namespace

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageMemoryUtilization"
    }
    target_value       = 80.0
    scale_in_cooldown  = 300
    scale_out_cooldown = 60
  }
}

