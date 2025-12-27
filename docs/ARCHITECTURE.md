# Architecture Documentation

## Overview

This infrastructure template provides a production-grade, cloud-agnostic foundation for deploying applications on AWS or GCP. It emphasizes clarity, determinism, and disaster recovery while remaining extensible.

## Design Principles

1. **Cloud-Agnostic**: Core abstractions work on both AWS and GCP
2. **Environment Isolation**: Strong isolation between environments
3. **Deterministic Deployments**: Explicit branch/tag/SHA selection
4. **Disaster Recovery**: Automated backup and restore capabilities
5. **No Magic**: Explicit, debuggable workflows

## Architecture Components

### Terraform Modules

Cloud-agnostic Terraform modules in `terraform/modules/`:

- **VPC**: Networking abstraction (VPC, subnets, NAT gateways)
- **Kubernetes**: EKS (AWS) and GKE (GCP) cluster provisioning
- **Database**: PostgreSQL and MySQL modules (RDS/Cloud SQL)
- **Storage**: Backend configuration (S3/GCS)
- **IAM**: Service accounts and IAM roles

### Terragrunt Configuration

Environment-specific configurations in `terragrunt/`:

- **Structure**: `{cloud}/{environment}/{component}/terragrunt.hcl`
- **Independence**: AWS and GCP folders are independent (can delete unused)
- **Common**: Shared configuration in `common/` directory

### Kubernetes Architecture

**Cluster Topology:**
- **Production**: Dedicated Kubernetes cluster (EKS/GKE)
- **Non-Production**: Shared cluster for development and develop-01
- **Isolation**: Network policies enforce namespace isolation

**Base Resources:**
- Namespaces per environment
- RBAC policies (namespace-scoped)
- Network policies (for shared cluster)
- Ingress controllers (cloud-specific)

### Jenkins CI/CD

**Deployment:**
- Runs in non-production Kubernetes cluster
- Access to both production and non-production clusters
- Kubernetes agents for dynamic scaling

**Pipelines:**
- **Build**: Container image build and registry push
- **Deploy**: Kubernetes deployment updates
- **DB Copy**: Database copy between environments
- **Env Reset**: Environment reset workflow

## Environment Strategy

### Development
- Shared Kubernetes cluster (nonprod)
- Cost-optimized resources (no NAT gateway)
- Shorter backup retention (3 days)

### Develop-01
- Shared Kubernetes cluster (nonprod)
- Feature branch testing environment
- Can copy data from production or development
- Can be reset/recreated

### Production
- Dedicated Kubernetes cluster
- High availability (multi-AZ)
- Extended backup retention (30 days)
- Deletion protection enabled
- Enhanced monitoring

## Cloud Provider Abstraction

### What's Abstracted

- Database connection strings (standardized format)
- Container registry URLs
- Kubernetes API endpoints
- Object storage operations

### What's Cloud-Specific

- Backend configuration (S3+DynamoDB vs GCS)
- IAM roles vs Service Accounts
- Load balancer controllers
- Storage classes

### Provider Independence

- `terragrunt/aws/` and `terragrunt/gcp/` are completely independent
- Users can delete the folder for the cloud they don't use
- Scripts auto-detect available cloud provider(s)

## Security

### Network Isolation
- Separate VPCs per environment
- Private subnets for databases
- Security groups/firewall rules restrict access

### Kubernetes Isolation
- Namespace isolation in shared cluster
- Network policies prevent cross-namespace communication
- RBAC scoped to namespaces

### Database Security
- Encryption at rest
- Private network access only
- Deletion protection for production
- Automated backups

## Disaster Recovery

### Backup Strategy
- Automated daily backups
- Configurable retention (3-30 days)
- Point-in-time recovery for production

### Recovery Procedures
- Database copy workflows
- Environment reset capabilities
- State backup before destructive operations

## Technology Versions

- **Terraform**: >= 1.5
- **Kubernetes**: 1.30
- **Jenkins**: 2.528.3-jdk21
- **PostgreSQL**: 15.4
- **MySQL**: 8.0.35

## Exclusions and Rationale

**GitOps (ArgoCD/Flux)**: Excluded. Imperative CD provides explicit control and easier debugging.

**Service Mesh (Istio/Linkerd)**: Excluded. Adds significant complexity. Can be added later if needed.

**Advanced Monitoring**: Out of scope initially. Infrastructure supports adding Prometheus/Grafana later.

**Multi-Region/DR**: Out of scope initially. Template focuses on single-region per environment.

