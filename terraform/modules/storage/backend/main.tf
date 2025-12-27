# Terraform Backend Module
# Provides cloud-agnostic backend configuration for Terraform state storage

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

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment name (development, develop-01, production)"
  type        = string
}

variable "region" {
  description = "AWS region or GCP region"
  type        = string
}

# AWS Backend Resources
resource "aws_s3_bucket" "terraform_state" {
  count  = var.cloud_provider == "aws" ? 1 : 0
  bucket = "${var.project_name}-terraform-state-${var.environment}"

  tags = {
    Name        = "${var.project_name}-terraform-state-${var.environment}"
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

resource "aws_s3_bucket_versioning" "terraform_state" {
  count  = var.cloud_provider == "aws" ? 1 : 0
  bucket = aws_s3_bucket.terraform_state[0].id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
  count  = var.cloud_provider == "aws" ? 1 : 0
  bucket = aws_s3_bucket.terraform_state[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "terraform_state" {
  count  = var.cloud_provider == "aws" ? 1 : 0
  bucket = aws_s3_bucket.terraform_state[0].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls     = true
  restrict_public_buckets = true
}

resource "aws_dynamodb_table" "terraform_state_lock" {
  count    = var.cloud_provider == "aws" ? 1 : 0
  name     = "${var.project_name}-terraform-state-lock-${var.environment}"
  hash_key = "LockID"
  billing_mode = "PAY_PER_REQUEST"

  attribute {
    name = "LockID"
    type = "S"
  }

  tags = {
    Name        = "${var.project_name}-terraform-state-lock-${var.environment}"
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

# GCP Backend Resources
resource "google_storage_bucket" "terraform_state" {
  count   = var.cloud_provider == "gcp" ? 1 : 0
  name    = "${var.project_name}-terraform-state-${var.environment}"
  project = var.project_name
  location = var.region

  uniform_bucket_level_access = true

  versioning {
    enabled = true
  }

  encryption {
    default_kms_key_name = null # Use default encryption
  }

  labels = {
    environment = var.environment
    managed-by  = "terraform"
  }
}

resource "google_storage_bucket_iam_member" "terraform_state_public_access" {
  count  = var.cloud_provider == "gcp" ? 1 : 0
  bucket = google_storage_bucket.terraform_state[0].name
  role   = "roles/storage.objectAdmin"
  member = "serviceAccount:${data.google_project.current[0].number}@cloudbuild.gserviceaccount.com"
}

data "google_project" "current" {
  count   = var.cloud_provider == "gcp" ? 1 : 0
  project = var.project_name
}

# Outputs
output "backend_config" {
  description = "Backend configuration for Terraform"
  value = var.cloud_provider == "aws" ? {
    backend = "s3"
    bucket  = aws_s3_bucket.terraform_state[0].bucket
    region  = var.region
    dynamodb_table = aws_dynamodb_table.terraform_state_lock[0].name
    encrypt = true
  } : {
    backend = "gcs"
    bucket  = google_storage_bucket.terraform_state[0].name
    prefix  = "terraform/state"
  }
}

output "bucket_name" {
  description = "State bucket name"
  value       = var.cloud_provider == "aws" ? aws_s3_bucket.terraform_state[0].bucket : google_storage_bucket.terraform_state[0].name
}

output "lock_table_name" {
  description = "DynamoDB lock table name (AWS only)"
  value       = var.cloud_provider == "aws" ? aws_dynamodb_table.terraform_state_lock[0].name : null
}

