# Production Environment VPC - GCP
# Production VPC configuration with enhanced security

include "root" {
  path = find_in_parent_folders()
}

include "gcp_common" {
  path = "../../common.hcl"
}

terraform {
  source = "../../../../terraform/modules/vpc"
}

inputs = {
  project_name   = "infra-template"
  environment    = "production"
  region         = "us-central1"
  vpc_cidr       = "10.0.0.0/16"

  enable_nat_gateway = true  # Required for production

  tags = {
    environment = "production"
    criticality = "high"
    managed-by  = "terraform"
  }
}

