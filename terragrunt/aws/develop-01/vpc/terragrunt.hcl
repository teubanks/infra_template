# Develop-01 Environment VPC - AWS
# Feature environment VPC configuration

include "root" {
  path = find_in_parent_folders()
}

include "aws_common" {
  path = "../../common.hcl"
}

terraform {
  source = "../../../../terraform/modules/vpc"
}

inputs = {
  project_name   = "infra-template"
  environment    = "develop-01"
  region         = "us-west-2"
  vpc_cidr       = "10.2.0.0/16"

  enable_nat_gateway = false  # Cost optimization for feature env

  tags = {
    Environment = "develop-01"
    Type        = "feature"
  }
}

