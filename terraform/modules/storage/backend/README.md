# Terraform Backend Module

Cloud-agnostic Terraform backend module for state storage with locking.

## Features

- **AWS**: S3 bucket for state storage + DynamoDB for state locking
- **GCP**: GCS bucket for state storage (native locking support)
- Versioning enabled
- Encryption enabled
- Public access blocked (AWS)

## Usage

```hcl
module "backend" {
  source = "./modules/storage/backend"

  cloud_provider = "aws"  # or "gcp"
  project_name   = "myproject"
  environment    = "production"
  region         = "us-west-2"
}
```

## Outputs

- `backend_config` - Backend configuration map for Terraform
- `bucket_name` - State bucket name
- `lock_table_name` - DynamoDB lock table name (AWS only)

