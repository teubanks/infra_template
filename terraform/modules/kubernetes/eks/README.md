# EKS Cluster Module

Terraform module for provisioning AWS EKS clusters with node groups.

## Features

- EKS cluster with configurable Kubernetes version
- Managed node groups with auto-scaling
- KMS encryption for secrets
- CloudWatch logging
- IAM roles and policies
- Optional cluster autoscaler support

## Usage

```hcl
module "eks" {
  source = "./modules/kubernetes/eks"

  cluster_name         = "my-cluster"
  environment          = "production"
  vpc_id               = module.vpc.vpc_id
  private_subnet_ids   = module.vpc.private_subnet_ids
  public_subnet_ids    = module.vpc.public_subnet_ids

  kubernetes_version   = "1.30"
  node_group_instance_types = ["t3.medium"]
  node_group_desired_size   = 3
  node_group_min_size       = 1
  node_group_max_size       = 5
}
```

## Outputs

- `cluster_id` - EKS cluster ID
- `cluster_arn` - EKS cluster ARN
- `cluster_name` - EKS cluster name
- `cluster_endpoint` - Endpoint for EKS control plane
- `kubeconfig` - kubectl config file contents
- `node_group_arn` - Node group ARN

