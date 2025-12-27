# Terragrunt Configurations

Environment-specific Terragrunt configurations organized by cloud provider.

## Structure

- `aws/` - AWS-specific configurations (OPTIONAL: Delete if using GCP only)
  - `common.hcl` - Shared AWS configuration
  - `nonprod/kubernetes/` - Shared non-production cluster
  - `development/` - Development environment
  - `develop-01/` - Develop-01 environment
  - `production/kubernetes/` - Dedicated production cluster
- `gcp/` - GCP-specific configurations (OPTIONAL: Delete if using AWS only)
  - `common.hcl` - Shared GCP configuration
  - Same structure as AWS
- `common/` - Shared Terragrunt configs (cloud-agnostic)

## Usage

- **AWS only**: Delete `gcp/` folder
- **GCP only**: Delete `aws/` folder
- **Both**: Keep both folders

## Environment Configuration

Each environment folder contains a `terragrunt.hcl` file that:
1. Includes common configuration
2. Specifies the Terraform module source
3. Defines environment-specific inputs

## Example: Deploying Development VPC

```bash
cd terragrunt/aws/development
terragrunt apply
```
