# Develop-01 PostgreSQL Database - GCP
# Feature environment database configuration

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
    private_subnet_names = ["subnet-mock1", "subnet-mock2"]
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan"]
}

inputs = {
  cloud_provider = "gcp"
  db_name        = "appdb"
  environment    = "develop-01"
  project_name   = "your-gcp-project-id"  # TODO: Set this
  region         = "us-central1"
  vpc_id         = dependency.vpc.outputs.network_name
  subnet_ids     = dependency.vpc.outputs.private_subnet_names

  postgresql_version = "15.4"
  instance_class     = "db-f1-micro"
  allocated_storage  = 20
  max_allocated_storage = 50

  backup_retention_period = 3  # Shorter retention for feature env
  multi_az                = false
  publicly_accessible     = false

  tags = {
    environment = "develop-01"
    type        = "feature"
  }
}

