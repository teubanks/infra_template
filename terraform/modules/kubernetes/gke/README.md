# GKE Cluster Module

Terraform module for provisioning Google Kubernetes Engine (GKE) clusters with node pools.

## Features

- GKE cluster with configurable Kubernetes version
- Managed node pools with auto-scaling
- Private cluster support
- Workload Identity
- Network policy support
- Shielded nodes

## Usage

```hcl
module "gke" {
  source = "./modules/kubernetes/gke"

  cluster_name    = "my-cluster"
  environment     = "production"
  project_id      = "my-project"
  region          = "us-central1"
  network_name    = module.vpc.network_name
  subnetwork_name = module.vpc.private_subnet_names[0]

  kubernetes_version         = "1.30"
  node_pool_machine_type     = "e2-medium"
  node_pool_initial_node_count = 3
  node_pool_min_node_count    = 1
  node_pool_max_node_count    = 5

  enable_private_nodes = true
}
```

## Outputs

- `cluster_id` - GKE cluster ID
- `cluster_name` - GKE cluster name
- `cluster_endpoint` - Endpoint for GKE control plane
- `kubeconfig` - kubectl config file contents
- `node_pool_id` - Node pool ID

