# Production Kubernetes Cluster - GCP (GKE)
# Dedicated production cluster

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
  config_path = "../vpc"

  mock_outputs = {
    network_name    = "vpc-mock"
    private_subnet_names = ["subnet-mock1", "subnet-mock2"]
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan"]
}

inputs = {
  cluster_name    = "production-cluster"
  environment     = "production"
  project_id      = "your-gcp-project-id"  # TODO: Set this
  region          = "us-central1"
  network_name    = dependency.vpc.outputs.network_name
  subnetwork_name = dependency.vpc.outputs.private_subnet_names[0]

  kubernetes_version         = "1.30"
  node_pool_machine_type     = "e2-standard-4"
  node_pool_initial_node_count = 5
  node_pool_min_node_count   = 3
  node_pool_max_node_count   = 10
  node_pool_disk_size_gb     = 50

  enable_autoscaling  = true
  enable_private_nodes = true
  enable_private_endpoint = false  # Set to true for stricter security

  labels = {
    environment = "production"
    criticality = "high"
  }
}

