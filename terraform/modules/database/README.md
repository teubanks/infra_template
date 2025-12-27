# Database Modules

Cloud-agnostic database modules supporting AWS RDS and GCP Cloud SQL.

## Modules

- `postgresql/` - PostgreSQL database module
- `mysql/` - MySQL database module

## Features

Both modules support:
- **AWS RDS**: Automated backups, encryption, multi-AZ, performance insights
- **GCP Cloud SQL**: Automated backups, high availability, point-in-time recovery
- Automatic password generation
- Storage autoscaling
- Production-ready defaults (deletion protection, enhanced monitoring)
- Network security (security groups/firewall rules)

## Database Versions

- **PostgreSQL**: Default 15.4 (latest stable as of 2024)
- **MySQL**: Default 8.0.35 (latest MySQL 8.0 as of 2024)

## Security

- Databases are deployed in private subnets by default
- Security groups (AWS) or firewall rules (GCP) restrict access
- Encryption at rest enabled
- Encryption in transit supported
- Automatic password generation with secure defaults

## Backup Configuration

- Automated daily backups
- Configurable retention period (default: 7 days)
- Point-in-time recovery for production environments
- Backup window: 03:00-04:00 UTC

