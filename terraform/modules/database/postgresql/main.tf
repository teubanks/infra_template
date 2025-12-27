# PostgreSQL Database Module
# Cloud-agnostic PostgreSQL module supporting RDS (AWS) and Cloud SQL (GCP)

terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }
}

# Variables
variable "cloud_provider" {
  description = "Cloud provider: 'aws' or 'gcp'"
  type        = string
  validation {
    condition     = contains(["aws", "gcp"], var.cloud_provider)
    error_message = "cloud_provider must be 'aws' or 'gcp'"
  }
}

variable "db_name" {
  description = "Database name"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "region" {
  description = "AWS region or GCP region"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID (AWS) or Network name (GCP)"
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet IDs for database (AWS) or subnetwork names (GCP)"
  type        = list(string)
}

variable "postgresql_version" {
  description = "PostgreSQL version"
  type        = string
  default     = "15.4"  # AWS RDS latest as of 2024
}

variable "instance_class" {
  description = "Database instance class/type"
  type        = string
  default     = "db.t3.micro"  # AWS default
}

variable "allocated_storage" {
  description = "Allocated storage in GB"
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Maximum allocated storage in GB (for autoscaling)"
  type        = number
  default     = 100
}

variable "backup_retention_period" {
  description = "Backup retention period in days"
  type        = number
  default     = 7
}

variable "backup_window" {
  description = "Backup window (AWS only)"
  type        = string
  default     = "03:00-04:00"
}

variable "maintenance_window" {
  description = "Maintenance window"
  type        = string
  default     = "sun:04:00-sun:05:00"
}

variable "multi_az" {
  description = "Enable multi-AZ deployment (AWS) or high availability (GCP)"
  type        = bool
  default     = false
}

variable "publicly_accessible" {
  description = "Make database publicly accessible"
  type        = bool
  default     = false
}

variable "master_username" {
  description = "Master username"
  type        = string
  default     = "postgres"
  sensitive   = true
}

variable "master_password" {
  description = "Master password (if not provided, will be generated)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "allowed_cidr_blocks" {
  description = "List of CIDR blocks allowed to access the database"
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Additional tags/labels"
  type        = map(string)
  default     = {}
}

locals {
  common_tags = merge(
    {
      Environment = var.environment
      ManagedBy   = "terraform"
      Database    = "postgresql"
    },
    var.tags
  )

  # Generate password if not provided
  password = var.master_password != "" ? var.master_password : random_password.db_password[0].result
}

# Random password generator (if password not provided)
resource "random_password" "db_password" {
  count   = var.master_password == "" ? 1 : 0
  length  = 16
  special = true
}

# AWS RDS PostgreSQL
resource "aws_db_subnet_group" "postgresql" {
  count      = var.cloud_provider == "aws" ? 1 : 0
  name       = "${var.project_name}-postgresql-${var.environment}"
  subnet_ids = var.subnet_ids

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-postgresql-subnet-group-${var.environment}"
    }
  )
}

resource "aws_security_group" "postgresql" {
  count = var.cloud_provider == "aws" ? 1 : 0
  name  = "${var.project_name}-postgresql-${var.environment}"
  vpc_id = var.vpc_id

  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = length(var.allowed_cidr_blocks) > 0 ? var.allowed_cidr_blocks : ["10.0.0.0/8"]
    description = "PostgreSQL access"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound"
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-postgresql-sg-${var.environment}"
    }
  )
}

resource "aws_db_instance" "postgresql" {
  count = var.cloud_provider == "aws" ? 1 : 0

  identifier = "${var.project_name}-postgresql-${var.environment}"

  engine         = "postgres"
  engine_version = var.postgresql_version
  instance_class = var.instance_class

  allocated_storage     = var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  storage_type         = "gp3"
  storage_encrypted     = true

  db_name  = var.db_name
  username = var.master_username
  password = local.password

  vpc_security_group_ids = [aws_security_group.postgresql[0].id]
  db_subnet_group_name   = aws_db_subnet_group.postgresql[0].name

  backup_retention_period = var.backup_retention_period
  backup_window           = var.backup_window
  maintenance_window      = var.maintenance_window

  multi_az               = var.multi_az
  publicly_accessible    = var.publicly_accessible
  skip_final_snapshot    = var.environment != "production"
  final_snapshot_identifier = var.environment == "production" ? "${var.project_name}-postgresql-${var.environment}-final-${formatdate("YYYY-MM-DD-hhmm", timestamp())}" : null

  enabled_cloudwatch_logs_exports = ["postgresql", "upgrade"]
  performance_insights_enabled    = var.environment == "production"
  deletion_protection              = var.environment == "production"

  tags = local.common_tags
}

# GCP Cloud SQL PostgreSQL
resource "google_sql_database_instance" "postgresql" {
  count   = var.cloud_provider == "gcp" ? 1 : 0
  name    = "${var.project_name}-postgresql-${var.environment}"
  project = var.project_name
  region  = var.region

  database_version = "POSTGRES_${replace(var.postgresql_version, ".", "_")}"

  settings {
    tier                        = var.instance_class
    availability_type           = var.multi_az ? "REGIONAL" : "ZONAL"
    disk_type                   = "PD_SSD"
    disk_size                   = var.allocated_storage
    disk_autoresize             = true
    disk_autoresize_limit       = var.max_allocated_storage

    backup_configuration {
      enabled                        = true
      start_time                     = "03:00"
      point_in_time_recovery_enabled = var.environment == "production"
      transaction_log_retention_days  = var.environment == "production" ? 7 : 3
      backup_retention_settings {
        retained_backups = var.backup_retention_period
        retention_unit   = "COUNT"
      }
    }

    ip_configuration {
      ipv4_enabled                                  = var.publicly_accessible
      private_network                               = var.vpc_id
      enable_private_path_for_google_cloud_services = true

      dynamic "authorized_networks" {
        for_each = var.allowed_cidr_blocks
        content {
          value = authorized_networks.value
        }
      }
    }

    maintenance_window {
      day          = 7  # Sunday
      hour         = 4
      update_track = "stable"
    }

    database_flags {
      name  = "log_checkpoints"
      value = "on"
    }

    database_flags {
      name  = "log_connections"
      value = "on"
    }

    database_flags {
      name  = "log_disconnections"
      value = "on"
    }

    deletion_protection_enabled = var.environment == "production"
  }

  labels = local.common_tags
}

resource "google_sql_database" "postgresql" {
  count    = var.cloud_provider == "gcp" ? 1 : 0
  name     = var.db_name
  instance = google_sql_database_instance.postgresql[0].name
  project  = var.project_name
}

resource "google_sql_user" "postgresql" {
  count    = var.cloud_provider == "gcp" ? 1 : 0
  name     = var.master_username
  instance = google_sql_database_instance.postgresql[0].name
  password = local.password
  project  = var.project_name
}

