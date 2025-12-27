# PostgreSQL Database Module

Cloud-agnostic PostgreSQL module supporting AWS RDS and GCP Cloud SQL.

## Features

- **AWS RDS**: PostgreSQL with automated backups, encryption, multi-AZ support
- **GCP Cloud SQL**: PostgreSQL with automated backups, high availability, point-in-time recovery
- Automatic password generation (if not provided)
- Storage autoscaling
- Production-ready defaults (deletion protection, enhanced monitoring)

## Usage

```hcl
module "postgresql" {
  source = "./modules/database/postgresql"

  cloud_provider = "aws"  # or "gcp"
  db_name        = "mydb"
  environment    = "production"
  project_name   = "myproject"
  region         = "us-west-2"
  vpc_id         = module.vpc.vpc_id
  subnet_ids     = module.vpc.private_subnet_ids

  postgresql_version = "15.4"
  instance_class     = "db.t3.medium"
  allocated_storage  = 100
  multi_az           = true
}
```

## Outputs

- `db_instance_id` - Database instance ID
- `db_instance_endpoint` - Database endpoint
- `db_instance_address` - Database address (hostname)
- `db_instance_port` - Database port (5432)
- `connection_string` - Full connection string (sensitive)

