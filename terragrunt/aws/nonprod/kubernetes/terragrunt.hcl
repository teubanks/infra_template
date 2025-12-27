# Non-Production Kubernetes Cluster - AWS (EKS)
# Shared cluster for development and develop-01 environments

include "root" {
  path = find_in_parent_folders()
}

include "aws_common" {
  path = "../../common.hcl"
}

terraform {
  source = "../../../../terraform/modules/kubernetes/eks"
}

dependency "vpc" {
  config_path = "../../development/vpc"

  mock_outputs = {
    vpc_id             = "vpc-mock"
    private_subnet_ids  = ["subnet-mock1", "subnet-mock2"]
    public_subnet_ids  = ["subnet-mock3", "subnet-mock4"]
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan"]
}

inputs = {
  cluster_name         = "nonprod-cluster"
  environment          = "nonprod"
  vpc_id               = dependency.vpc.outputs.vpc_id
  private_subnet_ids   = dependency.vpc.outputs.private_subnet_ids
  public_subnet_ids    = dependency.vpc.outputs.public_subnet_ids

  kubernetes_version   = "1.30"
  node_group_instance_types = ["t3.medium"]
  node_group_desired_size   = 2
  node_group_min_size       = 1
  node_group_max_size       = 5
  node_group_disk_size      = 30

  enable_cluster_autoscaler = true

  tags = {
    Environment = "nonprod"
    Shared      = "true"
  }
}

