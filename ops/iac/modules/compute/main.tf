# ============================================================================
# Compute Module - Main Resources
# ============================================================================
# This module creates an ECS Cluster with Fargate service for the API container,
# including IAM roles, security groups, log groups, and networking configuration.
# ============================================================================

# Data source for VPC CIDR
data "aws_vpc" "main" {
  id = var.vpc_id
}

# Data source for current AWS region (needed for log configuration)
data "aws_region" "current" {}

# ============================================================================
# IAM Roles
# ============================================================================

# ECS Task Execution Role
# This role is used by the ECS agent to pull images and write logs
resource "aws_iam_role" "ecs_task_execution" {
  name = "${var.project_name}-${var.environment}-ecs-task-execution-role"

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
      Name        = "${var.project_name}-${var.environment}-ecs-task-execution-role"
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  )
}

# Attach managed policy for ECS task execution
resource "aws_iam_role_policy_attachment" "ecs_task_execution" {
  role       = aws_iam_role.ecs_task_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Additional policy for Secrets Manager access
resource "aws_iam_role_policy" "ecs_task_execution_secrets" {
  name = "${var.project_name}-${var.environment}-ecs-task-execution-secrets"
  role = aws_iam_role.ecs_task_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = concat(
          [var.db_username_secret_arn, var.db_password_secret_arn],
          var.jwt_secret_arn != null ? [var.jwt_secret_arn] : []
        )
      }
    ]
  })
}

# ECS Task Role
# This role is used by the running container to access AWS services
resource "aws_iam_role" "ecs_task" {
  name = "${var.project_name}-${var.environment}-ecs-task-role"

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
      Name        = "${var.project_name}-${var.environment}-ecs-task-role"
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  )
}

# Task role policy for Secrets Manager access (if needed by application)
resource "aws_iam_role_policy" "ecs_task_secrets" {
  name = "${var.project_name}-${var.environment}-ecs-task-secrets"
  role = aws_iam_role.ecs_task.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = concat(
          [var.db_username_secret_arn, var.db_password_secret_arn],
          var.jwt_secret_arn != null ? [var.jwt_secret_arn] : []
        )
      }
    ]
  })
}

# Task role policy for AWS X-Ray tracing
resource "aws_iam_role_policy" "ecs_task_xray" {
  name = "${var.project_name}-${var.environment}-ecs-task-xray"
  role = aws_iam_role.ecs_task.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "xray:PutTraceSegments",
          "xray:PutTelemetryRecords",
          "xray:GetSamplingRules",
          "xray:GetSamplingTargets"
        ]
        Resource = "*"
      }
    ]
  })
}

# ============================================================================
# Security Group
# ============================================================================

# Security Group for ECS Tasks
resource "aws_security_group" "ecs" {
  name        = "${var.project_name}-${var.environment}-ecs-sg"
  description = "Security group for ECS tasks"
  vpc_id      = var.vpc_id

  # Inbound: Allow traffic from ALB on API port
  ingress {
    description     = "Allow inbound from ALB"
    from_port       = var.api_port
    to_port         = var.api_port
    protocol        = "tcp"
    security_groups = [var.alb_security_group_id]
  }

  # Outbound: Allow HTTPS to ECR, Secrets Manager, CloudWatch Logs
  egress {
    description = "Allow HTTPS outbound"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Outbound: Allow traffic to RDS and ElastiCache within VPC
  egress {
    description = "Allow database and cache access within VPC"
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    cidr_blocks = [data.aws_vpc.main.cidr_block]
  }

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-${var.environment}-ecs-sg"
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  )
}

# ============================================================================
# CloudWatch Log Group
# ============================================================================

resource "aws_cloudwatch_log_group" "api" {
  name              = "/ecs/${var.project_name}-${var.environment}-api"
  retention_in_days = var.log_retention_days

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-${var.environment}-api-logs"
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  )
}

# ============================================================================
# ECS Cluster
# ============================================================================

resource "aws_ecs_cluster" "main" {
  name = "${var.project_name}-${var.environment}-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-${var.environment}-cluster"
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  )
}

# ============================================================================
# ECS Task Definition
# ============================================================================

resource "aws_ecs_task_definition" "api" {
  family                   = "${var.project_name}-${var.environment}-api"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.api_cpu
  memory                   = var.api_memory
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn
  task_role_arn            = aws_iam_role.ecs_task.arn

  container_definitions = jsonencode([
    {
      name  = "api"
      image = var.ecr_image_api

      portMappings = [
        {
          containerPort = var.api_port
          protocol      = "tcp"
        }
      ]

      environment = [
        {
          name  = "PORT"
          value = tostring(var.api_port)
        },
        {
          name  = "NODE_ENV"
          value = var.node_env
        },
        {
          name  = "CORS_ORIGIN"
          value = var.cors_origin != null ? var.cors_origin : ""
        },
        {
          name  = "JWT_EXPIRES_IN"
          value = var.jwt_expires_in
        },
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
        },
        {
          name = "REDIS_URL"
          # Use rediss:// (TLS) if encryption in transit is enabled, otherwise redis://
          value = var.redis_encryption_in_transit ? "rediss://${var.redis_endpoint}:${var.redis_port}" : "redis://${var.redis_endpoint}:${var.redis_port}"
        },
        {
          name  = "RUN_MIGRATIONS_ON_STARTUP"
          value = var.run_migrations_on_startup ? "true" : "false"
        },
        {
          name  = "AWS_XRAY_DAEMON_ADDRESS"
          value = "127.0.0.1:2000"
        }
      ]

      secrets = concat(
        [
          {
            name      = "DB_USERNAME"
            valueFrom = var.db_username_secret_arn
          },
          {
            name      = "DB_PASSWORD"
            valueFrom = var.db_password_secret_arn
          }
        ],
        var.jwt_secret_arn != null ? [
          {
            name      = "JWT_SECRET"
            valueFrom = var.jwt_secret_arn
          }
        ] : []
      )

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.api.name
          "awslogs-region"        = data.aws_region.current.name
          "awslogs-stream-prefix" = "ecs"
        }
      }

      healthCheck = {
        command     = ["CMD-SHELL", "node -e \"require('http').get('http://localhost:${var.api_port}/health', (r) => {process.exit(r.statusCode === 200 ? 0 : 1)})\""]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 60
      }

      essential = true
    },
    {
      name  = "xray-daemon"
      image = "public.ecr.aws/xray/aws-xray-daemon:latest"

      command = ["-o"]

      portMappings = [
        {
          containerPort = 2000
          protocol      = "udp"
        },
        {
          containerPort = 2000
          protocol      = "tcp"
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.api.name
          "awslogs-region"        = data.aws_region.current.name
          "awslogs-stream-prefix" = "xray-daemon"
        }
      }

      essential = false
    }
  ])

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-${var.environment}-api-task"
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  )
}

# ============================================================================
# ECS Service
# ============================================================================

resource "aws_ecs_service" "api" {
  name             = "${var.project_name}-${var.environment}-api-service"
  cluster          = aws_ecs_cluster.main.id
  task_definition  = aws_ecs_task_definition.api.arn
  desired_count    = var.api_desired_count
  launch_type      = "FARGATE"
  platform_version = "LATEST"

  network_configuration {
    subnets          = var.private_subnets
    security_groups  = [aws_security_group.ecs.id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = var.api_target_group_arn
    container_name   = "api"
    container_port   = var.api_port
  }

  depends_on = [
    aws_ecs_task_definition.api
  ]

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-${var.environment}-api-service"
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  )
}
