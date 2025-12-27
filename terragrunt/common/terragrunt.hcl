# Common Terragrunt Configuration
# Shared configuration for all environments and cloud providers

# Generate provider configuration
generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF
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
EOF
}

# Remote state configuration (to be overridden by environment-specific configs)
remote_state {
  backend = "s3"  # Default, will be overridden per environment

  config = {
    # These will be set by environment-specific terragrunt.hcl files
  }

  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
}

# Common inputs
inputs = {
  # Common tags/labels
  common_tags = {
    ManagedBy   = "terraform"
    Project     = "infra_template"
  }
}

