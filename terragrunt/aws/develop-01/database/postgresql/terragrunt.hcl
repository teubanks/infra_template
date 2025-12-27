# Develop-01 PostgreSQL Database - AWS
# Feature environment database configuration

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
    private_subnet_ids = ["subnet-mock1", "subnet-mock2"]
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan"]
}

inputs = {
  cloud_provider = "aws"
  db_name        = "appdb"
  environment    = "develop-01"
  project_name   = "infra-template"
  region         = "us-west-2"
  vpc_id         = dependency.vpc.outputs.vpc_id
  subnet_ids     = dependency.vpc.outputs.private_subnet_ids

  postgresql_version = "15.4"
  instance_class     = "db.t3.micro"
  allocated_storage  = 20
  max_allocated_storage = 50

  backup_retention_period = 3  # Shorter retention for feature env
  enable_nat_gateway      = false
  multi_az                = false
  publicly_accessible     = false

  tags = {
    Environment = "develop-01"
    Type        = "feature"
  }
}

