# Jenkins Configuration as Code (JCasC)

Jenkins Configuration as Code files for automated Jenkins setup.

## Files

- `jenkins.yaml` - Main Jenkins configuration
  - Cloud configuration (Kubernetes)
  - Security settings
  - Job definitions
  - System configuration

## Configuration

The configuration uses environment variables:
- `JENKINS_ADMIN_PASSWORD` - Admin user password (set via Kubernetes secret)

## Kubernetes Agent Configuration

Jenkins is configured to use Kubernetes agents with:
- Image: `jenkins/inbound-agent:latest-jdk21`
- Resource limits: 2 CPU, 2Gi memory
- Docker socket mounted for container builds
- Service account: `jenkins` (with cluster permissions)

## Jobs

The following jobs are automatically created:
- `build` - Container build pipeline
- `deploy` - Kubernetes deployment pipeline
- `db-copy` - Database copy workflow
- `env-reset` - Environment reset workflow

