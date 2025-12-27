# Cloud-Agnostic Design

## Overview

This template is designed to work on both AWS and GCP with minimal changes. The architecture uses abstraction layers to hide cloud-specific details while maintaining flexibility.

## Cloud Provider Independence

### Folder Structure

The `terragrunt/` directory structure allows complete independence:

```
terragrunt/
├── aws/          # AWS-specific configs (OPTIONAL: Delete if using GCP only)
├── gcp/          # GCP-specific configs (OPTIONAL: Delete if using AWS only)
└── common/       # Shared configs (cloud-agnostic)
```

**Usage:**
- **AWS only**: Delete `terragrunt/gcp/` folder
- **GCP only**: Delete `terragrunt/aws/` folder
- **Both**: Keep both folders

### Auto-Detection

Scripts automatically detect available cloud provider(s):

```bash
./scripts/detect-cloud.sh
# Output: aws, gcp, both, or none
```

## Abstraction Layers

### Terraform Modules

Cloud-agnostic modules in `terraform/modules/` accept a `cloud_provider` parameter:

```hcl
module "vpc" {
  source = "./modules/vpc"

  cloud_provider = "aws"  # or "gcp"
  # ... other parameters
}
```

Modules handle cloud-specific resource creation internally.

### Terragrunt Configuration

Terragrunt configs inject cloud-specific values:

```hcl
# terragrunt/aws/development/vpc/terragrunt.hcl
inputs = {
  cloud_provider = "aws"
  region         = "us-west-2"
  # AWS-specific values
}
```

## Cloud-Specific Differences

### Backend Configuration

**AWS:**
```hcl
terraform {
  backend "s3" {
    bucket         = "terraform-state"
    key            = "terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-state-lock"
    encrypt        = true
  }
}
```

**GCP:**
```hcl
terraform {
  backend "gcs" {
    bucket = "terraform-state"
    prefix = "terraform/state"
  }
}
```

### IAM vs Service Accounts

**AWS:**
- IAM roles and policies
- Instance profiles
- Role assumption

**GCP:**
- Service accounts
- IAM bindings
- Workload Identity

### Load Balancers

**AWS:**
- AWS Load Balancer Controller
- Application Load Balancer
- Network Load Balancer

**GCP:**
- GCE Ingress
- Cloud Load Balancing
- GKE Ingress

### Storage Classes

**AWS:**
- `gp3` (default)
- `io1`, `io2` (provisioned IOPS)
- EBS volumes

**GCP:**
- `pd-standard`
- `pd-ssd`
- Persistent Disks

## Migration Guide

### AWS to GCP

1. **Delete AWS folder:**
   ```bash
   rm -rf terragrunt/aws/
   ```

2. **Update project ID:**
   - Update `project_name` in GCP Terragrunt configs
   - Update `project_id` in database modules

3. **Migrate state:**
   - Export Terraform state from S3
   - Import to GCS backend
   - Update backend configuration

4. **Update credentials:**
   - Replace AWS credentials with GCP service account
   - Update Jenkins credentials

5. **Redeploy:**
   ```bash
   cd terragrunt/gcp/development/vpc
   terragrunt apply
   ```

### GCP to AWS

1. **Delete GCP folder:**
   ```bash
   rm -rf terragrunt/gcp/
   ```

2. **Update region:**
   - Update `region` in AWS Terragrunt configs
   - Ensure region supports required services

3. **Migrate state:**
   - Export Terraform state from GCS
   - Import to S3 backend
   - Create DynamoDB table for locking

4. **Update credentials:**
   - Replace GCP credentials with AWS IAM
   - Update Jenkins credentials

5. **Redeploy:**
   ```bash
   cd terragrunt/aws/development/vpc
   terragrunt apply
   ```

## Cloud-Specific Considerations

### AWS

**Regions:**
- Ensure region supports EKS
- Check RDS availability
- Consider data residency requirements

**Costs:**
- NAT Gateway charges apply
- EBS volumes are charged per GB
- Data transfer costs between AZs

### GCP

**Regions:**
- Ensure region supports GKE
- Check Cloud SQL availability
- Consider data residency requirements

**Costs:**
- Cloud NAT charges apply
- Persistent Disk charges per GB
- Network egress charges

## Best Practices

1. **Start with one cloud**: Deploy to AWS or GCP first, then add the other
2. **Use consistent naming**: Keep resource names consistent across clouds
3. **Test migrations**: Test cloud migration in development first
4. **Document differences**: Document any cloud-specific customizations
5. **Validate isolation**: Run isolation validation after migration

## Limitations

### What Cannot Be Abstracted

- Backend configuration (S3 vs GCS)
- IAM model (roles vs service accounts)
- Load balancer implementation
- Storage class names
- Some networking concepts (VPC peering, etc.)

### What Requires Cloud-Specific Code

- Container registry authentication
- Database connection methods
- Secret management
- Monitoring integration

## Future Enhancements

Potential additions for better cloud abstraction:
- Azure support
- Multi-cloud deployments
- Cloud-agnostic secret management
- Unified monitoring across clouds

