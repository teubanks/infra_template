# Production PostgreSQL Database - GCP
# Production database configuration with high availability

include "root" {
  path = find_in_parent_folders()
}

include "gcp_common" {
  path = "../../../common.hcl"
}

terraform {
  source = "../../../../../terraform/modules/database/postgresql"
}

dependency "vpc" {
  config_path = "../vpc"

  mock_outputs = {
    network_name    = "vpc-mock"
    private_subnet_names = ["subnet-mock1", "subnet-mock2", "subnet-mock3"]
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan"]
}

inputs = {
  cloud_provider = "gcp"
  db_name        = "appdb"
  environment    = "production"
  project_name   = "your-gcp-project-id"  # TODO: Set this
  region         = "us-central1"
  vpc_id         = dependency.vpc.outputs.network_name
  subnet_ids     = dependency.vpc.outputs.private_subnet_names

  postgresql_version = "15.4"
  instance_class     = "db-custom-4-15360"  # Production-grade instance
  allocated_storage  = 100
  max_allocated_storage = 500

  backup_retention_period = 30  # Extended retention for production
  multi_az                = true  # High availability
  publicly_accessible     = false

  tags = {
    environment = "production"
    criticality = "high"
    managed-by  = "terraform"
  }
}

