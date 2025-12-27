# Non-Production Kubernetes Cluster - GCP (GKE)
# Shared cluster for development and develop-01 environments

include "root" {
  path = find_in_parent_folders()
}

include "gcp_common" {
  path = "../../common.hcl"
}

terraform {
  source = "../../../../terraform/modules/kubernetes/gke"
}

dependency "vpc" {
  config_path = "../../development/vpc"

  mock_outputs = {
    network_name    = "vpc-mock"
    private_subnet_names = ["subnet-mock1", "subnet-mock2"]
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan"]
}

inputs = {
  cluster_name    = "nonprod-cluster"
  environment     = "nonprod"
  project_id      = "your-gcp-project-id"  # TODO: Set this
  region          = "us-central1"
  network_name    = dependency.vpc.outputs.network_name
  subnetwork_name = dependency.vpc.outputs.private_subnet_names[0]

  kubernetes_version         = "1.30"
  node_pool_machine_type     = "e2-medium"
  node_pool_initial_node_count = 2
  node_pool_min_node_count   = 1
  node_pool_max_node_count   = 5
  node_pool_disk_size_gb     = 30

  enable_autoscaling  = true
  enable_private_nodes = true
  enable_private_endpoint = false

  labels = {
    environment = "nonprod"
    shared      = "true"
  }
}

