# Jenkins Configuration

Jenkins pipeline definitions and configuration.

## Structure

- `pipelines/` - Declarative pipeline definitions
  - `build.groovy` - Container build pipeline
  - `deploy.groovy` - Kubernetes deployment pipeline
  - `db-copy.groovy` - Database copy workflow
  - `env-reset.groovy` - Environment reset workflow
- `jobs/` - Jenkins job definitions (JCasC)
- `Dockerfile` - Jenkins controller image

Jenkins runs in the non-production Kubernetes cluster and has access to both production and non-production clusters.

