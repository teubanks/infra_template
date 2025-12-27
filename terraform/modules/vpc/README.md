# VPC/Networking Module

Cloud-agnostic VPC module supporting AWS and GCP.

## Features

- **AWS**: VPC, public/private subnets, Internet Gateway, NAT Gateway
- **GCP**: VPC network, public/private subnets, Cloud Router, Cloud NAT
- Multi-AZ support
- Configurable NAT Gateway/Cloud NAT
- Tagging/labeling support

## Usage

```hcl
module "vpc" {
  source = "./modules/vpc"

  cloud_provider = "aws"  # or "gcp"
  project_name   = "myproject"
  environment    = "production"
  region         = "us-west-2"
  vpc_cidr       = "10.0.0.0/16"

  enable_nat_gateway = true
}
```

## Outputs

- `vpc_id` - VPC ID (AWS) or Network name (GCP)
- `vpc_cidr` - VPC CIDR block
- `public_subnet_ids` - List of public subnet IDs
- `private_subnet_ids` - List of private subnet IDs
- `internet_gateway_id` - Internet Gateway ID (AWS only)
- `nat_gateway_id` - NAT Gateway ID (AWS only)
- `network_name` - Network name (GCP only)

