# ============================================================================
# Data Module - Main Resources
# ============================================================================
# This module creates RDS (PostgreSQL/MySQL) and ElastiCache (Redis) instances
# in private subnets with proper security groups and Secrets Manager integration.
# ============================================================================

# Data source for current AWS region
data "aws_region" "current" {}

# Data source for VPC CIDR
data "aws_vpc" "main" {
  id = var.vpc_id
}

# ============================================================================
# Secrets Manager Data Sources
# ============================================================================

data "aws_secretsmanager_secret" "db_username" {
  name = var.db_username_secret_name
}

data "aws_secretsmanager_secret_version" "db_username" {
  secret_id = data.aws_secretsmanager_secret.db_username.id
}

data "aws_secretsmanager_secret" "db_password" {
  name = var.db_password_secret_name
}

data "aws_secretsmanager_secret_version" "db_password" {
  secret_id = data.aws_secretsmanager_secret.db_password.id
}

data "aws_secretsmanager_secret" "jwt_secret" {
  count = var.jwt_secret_name != null ? 1 : 0
  name  = var.jwt_secret_name
}

# Parse JSON secrets (assuming secrets are stored as JSON with 'username' and 'password' keys)
# If secrets are plain strings, we'll use them directly
locals {
  db_username = try(jsondecode(data.aws_secretsmanager_secret_version.db_username.secret_string)["username"], data.aws_secretsmanager_secret_version.db_username.secret_string)
  db_password = try(jsondecode(data.aws_secretsmanager_secret_version.db_password.secret_string)["password"], data.aws_secretsmanager_secret_version.db_password.secret_string)

  # Determine database port based on engine
  db_port = var.db_engine == "postgres" ? 5432 : 3306

  # Determine engine version (use valid versions available in AWS)
  # PostgreSQL 15.8 and MySQL 8.0.35 are stable versions
  db_engine_version = var.db_engine == "postgres" ? "15.8" : "8.0.35"
}

# ============================================================================
# RDS Resources
# ============================================================================

# DB Subnet Group
resource "aws_db_subnet_group" "main" {
  name       = "${var.project_name}-db-subnet-group-${var.environment}"
  subnet_ids = var.private_subnets

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-db-subnet-group-${var.environment}"
    }
  )
}

# Security Group for RDS
resource "aws_security_group" "rds" {
  name        = "${var.project_name}-rds-sg-${var.environment}"
  description = "Security group for RDS database instance"
  vpc_id      = var.vpc_id

  ingress {
    description     = "Allow database access from ECS tasks"
    from_port       = local.db_port
    to_port         = local.db_port
    protocol        = "tcp"
    security_groups = [var.ecs_security_group_id]
  }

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
      Name = "${var.project_name}-rds-sg-${var.environment}"
    }
  )
}

# RDS Instance - Only create in primary region
resource "aws_db_instance" "main" {
  count = var.is_primary_region ? 1 : 0

  identifier     = "${var.project_name}-db-${var.environment}"
  engine         = var.db_engine
  engine_version = local.db_engine_version
  instance_class = var.db_instance_class

  allocated_storage     = var.db_allocated_storage
  max_allocated_storage = var.db_allocated_storage * 2
  storage_type          = "gp3"
  storage_encrypted     = true

  db_name  = var.db_name
  username = local.db_username
  password = local.db_password

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.rds.id]

  multi_az                = var.db_multi_az
  publicly_accessible     = false
  skip_final_snapshot     = var.db_skip_final_snapshot
  deletion_protection     = var.db_deletion_protection
  backup_retention_period = var.db_backup_retention_period
  backup_window           = var.db_backup_window
  maintenance_window      = var.db_maintenance_window

  # Enable cross-region backup copy for warm-standby
  copy_tags_to_snapshot = true

  enabled_cloudwatch_logs_exports = var.db_engine == "postgres" ? ["postgresql", "upgrade"] : ["error", "general", "slowquery"]

  performance_insights_enabled          = true
  performance_insights_retention_period = 7

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-db-${var.environment}"
    }
  )
}

# ============================================================================
# ElastiCache Resources
# ============================================================================

# ElastiCache Subnet Group
resource "aws_elasticache_subnet_group" "main" {
  name       = "${var.project_name}-cache-subnet-group-${var.environment}"
  subnet_ids = var.private_subnets

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-cache-subnet-group-${var.environment}"
    }
  )
}

# Security Group for ElastiCache
resource "aws_security_group" "elasticache" {
  name        = "${var.project_name}-elasticache-sg-${var.environment}"
  description = "Security group for ElastiCache Redis cluster"
  vpc_id      = var.vpc_id

  ingress {
    description     = "Allow Redis access from ECS tasks"
    from_port       = 6379
    to_port         = 6379
    protocol        = "tcp"
    security_groups = [var.ecs_security_group_id]
  }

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
      Name = "${var.project_name}-elasticache-sg-${var.environment}"
    }
  )
}

# ElastiCache Replication Group (Redis) - Only create in primary region
resource "aws_elasticache_replication_group" "main" {
  count = var.is_primary_region ? 1 : 0

  replication_group_id = "${var.project_name}-redis-${var.environment}"
  description          = "Redis cluster for ${var.project_name}"

  engine               = "redis"
  engine_version       = var.redis_engine_version
  node_type            = var.redis_node_type
  num_cache_clusters   = var.redis_num_cache_nodes
  port                 = 6379
  parameter_group_name = "default.redis7"

  subnet_group_name  = aws_elasticache_subnet_group.main.name
  security_group_ids = [aws_security_group.elasticache.id]

  at_rest_encryption_enabled = var.redis_encryption_at_rest
  transit_encryption_enabled = var.redis_encryption_in_transit

  automatic_failover_enabled = var.redis_automatic_failover_enabled && var.redis_num_cache_nodes >= 2
  multi_az_enabled           = var.redis_automatic_failover_enabled && var.redis_num_cache_nodes >= 2

  # Enable hourly snapshots for RPO ≤ 1h (snapshot_retention_limit = 1 means keep 1 snapshot)
  snapshot_retention_limit = var.is_primary_region && var.enable_cross_region_snapshot_replication ? max(var.redis_snapshot_retention_limit, 1) : var.redis_snapshot_retention_limit
  snapshot_window          = "03:00-05:00"

  maintenance_window = "mon:05:00-mon:06:00"

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-redis-${var.environment}"
    }
  )
}

