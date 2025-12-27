# Database Backup/Restore Automation Hooks
# Provides resources and outputs for database backup/restore operations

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

variable "db_instance_id" {
  description = "Database instance ID"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "backup_retention_days" {
  description = "Number of days to retain backups"
  type        = number
  default     = 30
}

# AWS RDS Snapshot
resource "aws_db_snapshot" "manual" {
  count              = var.cloud_provider == "aws" ? 1 : 0
  db_instance_identifier = var.db_instance_id
  db_snapshot_identifier = "${var.db_instance_id}-manual-${formatdate("YYYY-MM-DD-hhmm", timestamp())}"

  tags = {
    Name        = "${var.db_instance_id}-manual-snapshot"
    Environment = var.environment
    ManagedBy   = "terraform"
    Type        = "manual"
  }
}

# GCP Cloud SQL Backup (automated backups are configured in the instance)
# This resource provides a way to trigger manual exports
resource "google_storage_bucket" "sql_backup" {
  count   = var.cloud_provider == "gcp" ? 1 : 0
  name    = "${var.db_instance_id}-backups-${var.environment}"
  project = var.project_name
  location = var.region

  uniform_bucket_level_access = true

  lifecycle_rule {
    condition {
      age = var.backup_retention_days
    }
    action {
      type = "Delete"
    }
  }

  labels = {
    environment = var.environment
    managed-by  = "terraform"
    purpose     = "sql-backup"
  }
}

variable "project_name" {
  description = "Project name (GCP only)"
  type        = string
  default     = ""
}

variable "region" {
  description = "Region (GCP only)"
  type        = string
  default     = ""
}

