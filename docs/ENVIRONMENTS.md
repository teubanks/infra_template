# Environment Strategy

## Environment Overview

This template supports three environments with different isolation and resource allocation strategies.

## Environments

### Development

**Purpose**: Local/shared development environment

**Characteristics:**
- Shared Kubernetes cluster (nonprod)
- Cost-optimized (no NAT gateway, smaller instances)
- Shorter backup retention (3 days)
- Can be reset/recreated

**Infrastructure:**
- VPC: `10.1.0.0/16`
- Kubernetes: Shared nonprod cluster, `development` namespace
- Database: PostgreSQL/MySQL (small instance)

**Access:**
- Developers have full access
- Can be used for integration testing

### Develop-01

**Purpose**: Deployed environment for testing feature branches

**Characteristics:**
- Shared Kubernetes cluster (nonprod)
- Can copy data from production or development
- Can be reset/recreated
- Cost-optimized

**Infrastructure:**
- VPC: `10.2.0.0/16`
- Kubernetes: Shared nonprod cluster, `develop-01` namespace
- Database: PostgreSQL/MySQL (small instance)

**Use Cases:**
- Feature branch testing
- Pre-production validation
- Database copy testing

**Isolation:**
- Network policies prevent cross-namespace access
- Separate VPC from development
- Separate database instance

### Production

**Purpose**: Production environment with highest isolation

**Characteristics:**
- Dedicated Kubernetes cluster
- High availability (multi-AZ)
- Extended backup retention (30 days)
- Deletion protection
- Enhanced monitoring

**Infrastructure:**
- VPC: `10.0.0.0/16`
- Kubernetes: Dedicated production cluster
- Database: PostgreSQL/MySQL (production-grade instance, multi-AZ)

**Access:**
- Restricted access
- Requires explicit approval for changes
- Cannot be reset

## Isolation Strategy

### Network Isolation

Each environment has:
- Separate VPC
- Separate subnets
- No VPC peering (by default)
- Security groups/firewall rules prevent cross-environment access

### Kubernetes Isolation

**Production:**
- Dedicated cluster
- Complete isolation from non-production

**Non-Production:**
- Shared cluster
- Namespace isolation
- Network policies enforce namespace boundaries

### Database Isolation

- Separate database instances per environment
- Private network access only
- No cross-environment database connections
- Separate backup schedules

### IAM/RBAC Isolation

- Environment-specific service accounts
- Namespace-scoped RBAC
- Jenkins jobs scoped to environments
- Terraform state access restricted per environment

## Environment Lifecycle

### Creation

1. Initialize Terraform backend
2. Deploy VPC
3. Deploy Kubernetes cluster (if production or first nonprod)
4. Deploy database
5. Apply Kubernetes manifests

### Reset (Development/Develop-01 only)

1. Validate target (never production)
2. Export current state
3. Destroy infrastructure
4. Recreate infrastructure
5. Restore database from development (optional)
6. Verify health

### Database Copy

1. Validate source and destination
2. Safety checks (production protection)
3. Backup destination (if exists)
4. Copy database
5. Verify copy

## Validation

Run environment isolation validation:

```bash
./scripts/validate-isolation.sh
```

This validates:
- VPC isolation
- Database isolation
- Kubernetes cluster isolation
- RBAC isolation
- Security group/firewall rules
- Terraform state isolation

## Best Practices

1. **Never reset production**: Production environment cannot be reset
2. **Use develop-01 for feature testing**: Isolated from development
3. **Copy data carefully**: Always validate source and destination
4. **Monitor costs**: Non-production environments are cost-optimized
5. **Regular validation**: Run isolation validation regularly

