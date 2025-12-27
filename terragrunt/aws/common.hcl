# AWS Common Configuration
# Shared AWS-specific configuration

# AWS provider configuration
generate "aws_provider" {
  path      = "aws_provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      ManagedBy = "terraform"
      Project   = "infra_template"
    }
  }
}
EOF
}

# Remote state backend for AWS
remote_state {
  backend = "s3"

  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
}

# Common AWS inputs
inputs = {
  cloud_provider = "aws"
}

