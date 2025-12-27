# Cloud-Agnostic Infrastructure Template

A production-grade, cloud-agnostic infrastructure template supporting AWS and GCP with Terraform/Terragrunt, Jenkins CI/CD, and Kubernetes.

## Overview

This template provides a complete infrastructure foundation for startups and mid-size companies, emphasizing clarity, determinism, and disaster recovery. It supports multiple environments (development, develop-01, production) with automated workflows for database copying and environment lifecycle management.

## Key Features

- **Cloud-Agnostic**: Works on AWS or GCP with minimal changes
- **Multi-Environment**: Supports development, develop-01, and production environments
- **Kubernetes**: Production uses dedicated cluster; non-production environments share a cluster with namespace isolation
- **CI/CD**: Jenkins-based pipelines for building, deploying, and managing infrastructure
- **Database Management**: Automated database copy workflows with safety controls
- **Environment Lifecycle**: Automated environment reset and recreation workflows

## Architecture

- **Terraform**: Cloud-agnostic modules for infrastructure provisioning
- **Terragrunt**: Environment-specific configurations and cloud provider abstraction
- **Jenkins**: CI/CD pipelines running in Kubernetes
- **Kubernetes**: Managed clusters (EKS/GKE) with namespace isolation

## Quick Start

### Prerequisites

- Terraform >= 1.5
- Terragrunt >= 0.40
- kubectl >= 1.30
- AWS CLI (for AWS) or gcloud CLI (for GCP)
- Docker
- Git

### 15-Minute Setup

1. **Clone and configure:**
   ```bash
   git clone <repository-url>
   cd infra_template

   # Choose your cloud provider
   # AWS only: rm -rf terragrunt/gcp/
   # GCP only: rm -rf terragrunt/aws/
   ```

2. **Initialize Terraform backend:**
   ```bash
   # For AWS
   ./scripts/terraform-backend-init.sh \
     --cloud-provider aws \
     --environment development \
     --region us-west-2 \
     --project-name myproject

   # For GCP
   ./scripts/terraform-backend-init.sh \
     --cloud-provider gcp \
     --environment development \
     --region us-central1 \
     --project-name myproject
   ```

3. **Deploy development environment:**
   ```bash
   cd terragrunt/aws/development/vpc  # or gcp/development/vpc
   terragrunt apply
   ```

4. **Deploy Kubernetes cluster:**
   ```bash
   cd ../../nonprod/kubernetes
   terragrunt apply
   ```

5. **Deploy Jenkins:**
   ```bash
   kubectl apply -f kubernetes/jenkins/
   ```

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for detailed setup instructions.

## Environments

- **development**: Local/shared development environment
- **develop-01**: Deployed environment for testing feature branches
- **production**: Production environment with dedicated Kubernetes cluster

## Usage

### Common Workflows

**Build and deploy an application:**
```bash
# Build container image
jenkins-cli build build --param IMAGE_NAME=myapp --param IMAGE_TAG=latest

# Deploy to environment
jenkins-cli build deploy \
  --param ENVIRONMENT=development \
  --param DEPLOYMENT_NAME=myapp \
  --param CONTAINER_NAME=myapp \
  --param IMAGE_REF=myregistry/myapp:latest
```

**Copy database between environments:**
```bash
./scripts/db-copy.sh \
  --source-env development \
  --dest-env develop-01 \
  --db-type postgresql \
  --dest-db-name myapp
```

**Reset a feature environment:**
```bash
./scripts/env-reset.sh \
  --target-env develop-01 \
  --restore-db
```

### Validation

**Validate environment isolation:**
```bash
./scripts/validate-isolation.sh
```

## Documentation

- [Architecture](docs/ARCHITECTURE.md) - Detailed architecture decisions
- [Environments](docs/ENVIRONMENTS.md) - Environment isolation strategy
- [Workflows](docs/WORKFLOWS.md) - Operational workflows
- [Cloud Agnostic](docs/CLOUD_AGNOSTIC.md) - Cloud abstraction patterns
- [Troubleshooting](docs/TROUBLESHOOTING.md) - Common issues and solutions

## License

MIT License - see [LICENSE](LICENSE) file for details.

