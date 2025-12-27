# GCP Common Configuration
# Shared GCP-specific configuration

# GCP provider configuration
generate "gcp_provider" {
  path      = "gcp_provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF
provider "google" {
  project = var.gcp_project_id
  region  = var.gcp_region
}
EOF
}

# Remote state backend for GCP
remote_state {
  backend = "gcs"

  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
}

# Common GCP inputs
inputs = {
  cloud_provider = "gcp"
}

