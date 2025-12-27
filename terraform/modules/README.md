# Terraform Modules

Cloud-agnostic Terraform modules for infrastructure provisioning.

## Module Structure

- `vpc/` - VPC/networking abstraction
- `kubernetes/` - EKS/GKE cluster provisioning
- `database/` - Database abstraction (PostgreSQL, MySQL)
  - `postgresql/` - PostgreSQL (RDS/Cloud SQL)
  - `mysql/` - MySQL (RDS/Cloud SQL)
- `jenkins/` - Jenkins infrastructure
- `container-registry/` - ECR/GCR abstraction
- `storage/` - S3/GCS abstraction
- `iam/` - IAM/service accounts

All modules are designed to be cloud-agnostic and accept parameters to configure for AWS or GCP.

