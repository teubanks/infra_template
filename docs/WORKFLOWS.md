# Operational Workflows

## Overview

This document describes common operational workflows for managing infrastructure and applications.

## Build and Deploy Workflow

### Build Container Image

**Jenkins Pipeline:**
```groovy
build job: 'build',
  parameters: [
    string(name: 'IMAGE_NAME', value: 'myapp'),
    string(name: 'IMAGE_TAG', value: 'v1.0.0'),
    choice(name: 'CLOUD_PROVIDER', value: 'auto')
  ]
```

**Manual:**
```bash
jenkins-cli build build \
  --param IMAGE_NAME=myapp \
  --param IMAGE_TAG=$(git rev-parse --short HEAD) \
  --param CLOUD_PROVIDER=aws
```

**What it does:**
1. Checks out source code
2. Detects cloud provider (AWS/GCP)
3. Authenticates to container registry (ECR/GCR)
4. Builds Docker image
5. Tags with commit SHA and `latest`
6. Pushes to registry

### Deploy to Kubernetes

**Jenkins Pipeline:**
```groovy
build job: 'deploy',
  parameters: [
    choice(name: 'ENVIRONMENT', value: 'development'),
    string(name: 'DEPLOYMENT_NAME', value: 'myapp'),
    string(name: 'CONTAINER_NAME', value: 'myapp'),
    string(name: 'IMAGE_REF', value: 'myregistry/myapp:abc123')
  ]
```

**Manual:**
```bash
jenkins-cli build deploy \
  --param ENVIRONMENT=development \
  --param DEPLOYMENT_NAME=myapp \
  --param CONTAINER_NAME=myapp \
  --param IMAGE_REF=myregistry/myapp:abc123
```

**What it does:**
1. Validates parameters
2. Selects Kubernetes cluster context (production vs nonprod)
3. Updates deployment with new image
4. Waits for rollout
5. Verifies deployment health

## Database Copy Workflow

### Copy Database Between Environments

**Script:**
```bash
./scripts/db-copy.sh \
  --source-env development \
  --dest-env develop-01 \
  --db-type postgresql \
  --dest-db-name myapp
```

**Jenkins Pipeline:**
```groovy
build job: 'db-copy',
  parameters: [
    choice(name: 'SOURCE_ENV', value: 'development'),
    choice(name: 'DEST_ENV', value: 'develop-01'),
    choice(name: 'DB_TYPE', value: 'postgresql'),
    string(name: 'DEST_DB_NAME', value: 'myapp')
  ]
```

**Safety Controls:**
- Cannot copy to production without `--force`
- Requires confirmation when copying from production
- Source and destination must be different
- Creates backup before overwrite

**What it does:**
1. Validates source and destination
2. Performs safety checks
3. Gets database connection details
4. Creates backup of destination (if exists)
5. Copies database (pg_dump/pg_restore or mysqldump)
6. Verifies copy

## Environment Reset Workflow

### Reset Feature Environment

**Script:**
```bash
./scripts/env-reset.sh \
  --target-env develop-01 \
  --restore-db
```

**Jenkins Pipeline:**
```groovy
build job: 'env-reset',
  parameters: [
    choice(name: 'TARGET_ENV', value: 'develop-01'),
    booleanParam(name: 'RESTORE_DB', value: true)
  ]
```

**Safety Controls:**
- Production cannot be reset
- Requires confirmation unless `--force`
- Creates state backup before destruction

**What it does:**
1. Validates target environment (never production)
2. Exports current state (backup)
3. Destroys infrastructure via Terragrunt
4. Recreates infrastructure via Terragrunt
5. Restores database from development (if requested)
6. Verifies environment health

## Rollback Workflow

### Rollback Deployment

**Manual:**
```bash
# Get previous image tag
PREVIOUS_TAG=$(kubectl get deployment myapp -n development -o jsonpath='{.spec.template.spec.containers[0].image}')

# Deploy previous version
jenkins-cli build deploy \
  --param ENVIRONMENT=development \
  --param DEPLOYMENT_NAME=myapp \
  --param CONTAINER_NAME=myapp \
  --param IMAGE_REF=$PREVIOUS_TAG
```

**What it does:**
1. Identifies previous image version
2. Deploys previous version using deploy pipeline
3. Verifies rollback

## Validation Workflows

### Validate Environment Isolation

```bash
./scripts/validate-isolation.sh
```

**What it validates:**
- VPC isolation
- Database isolation
- Kubernetes cluster isolation
- RBAC isolation
- Security group/firewall rules
- Terraform state isolation

### Cloud Provider Detection

```bash
./scripts/detect-cloud.sh
```

**Output:**
- `aws`: AWS only
- `gcp`: GCP only
- `both`: Both AWS and GCP
- `none`: No cloud provider detected

## Best Practices

1. **Always validate before destructive operations**: Use `--dry-run` when available
2. **Backup before overwrite**: Database copy creates backups automatically
3. **Use explicit tags**: Avoid `latest` tag in production
4. **Test in develop-01 first**: Validate changes before production
5. **Monitor deployments**: Check rollout status and health after deployment
6. **Document changes**: Keep track of what was deployed and when

## Troubleshooting

See [TROUBLESHOOTING.md](TROUBLESHOOTING.md) for common issues and solutions.

