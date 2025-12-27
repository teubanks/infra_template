# Production PostgreSQL Database - AWS
# Production database configuration with high availability

include "root" {
  path = find_in_parent_folders()
}

include "aws_common" {
  path = "../../../common.hcl"
}

terraform {
  source = "../../../../../terraform/modules/database/postgresql"
}

dependency "vpc" {
  config_path = "../vpc"

  mock_outputs = {
    vpc_id    = "vpc-mock"
    private_subnet_ids = ["subnet-mock1", "subnet-mock2", "subnet-mock3"]
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan"]
}

inputs = {
  cloud_provider = "aws"
  db_name        = "appdb"
  environment    = "production"
  project_name   = "infra-template"
  region         = "us-west-2"
  vpc_id         = dependency.vpc.outputs.vpc_id
  subnet_ids     = dependency.vpc.outputs.private_subnet_ids

  postgresql_version = "15.4"
  instance_class     = "db.r6g.large"  # Production-grade instance
  allocated_storage  = 100
  max_allocated_storage = 500

  backup_retention_period = 30  # Extended retention for production
  multi_az                = true  # High availability
  publicly_accessible     = false

  tags = {
    Environment = "production"
    Criticality = "high"
    ManagedBy   = "terraform"
  }
}

