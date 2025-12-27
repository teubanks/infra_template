# MySQL Database Module

Cloud-agnostic MySQL module supporting AWS RDS and GCP Cloud SQL.

## Features

- **AWS RDS**: MySQL with automated backups, encryption, multi-AZ support
- **GCP Cloud SQL**: MySQL with automated backups, high availability, point-in-time recovery
- Automatic password generation (if not provided)
- Storage autoscaling
- Production-ready defaults (deletion protection, enhanced monitoring)

## Usage

```hcl
module "mysql" {
  source = "./modules/database/mysql"

  cloud_provider = "aws"  # or "gcp"
  db_name        = "mydb"
  environment    = "production"
  project_name   = "myproject"
  region         = "us-west-2"
  vpc_id         = module.vpc.vpc_id
  subnet_ids     = module.vpc.private_subnet_ids

  mysql_version   = "8.0.35"
  instance_class  = "db.t3.medium"
  allocated_storage = 100
  multi_az        = true
}
```

## Outputs

- `db_instance_id` - Database instance ID
- `db_instance_endpoint` - Database endpoint
- `db_instance_address` - Database address (hostname)
- `db_instance_port` - Database port (3306)
- `connection_string` - Full connection string (sensitive)

