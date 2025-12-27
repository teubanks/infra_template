# Development Environment - GCP
# Basic development environment configuration

include "root" {
  path = find_in_parent_folders()
}

include "gcp_common" {
  path = "../common.hcl"
}

terraform {
  source = "../../../terraform/modules/vpc"
}

inputs = {
  project_name   = "infra-template"
  environment    = "development"
  region         = "us-central1"
  vpc_cidr       = "10.1.0.0/16"

  enable_nat_gateway = false  # Cost optimization for dev

  tags = {
    environment = "development"
  }
}

