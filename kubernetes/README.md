# Kubernetes Manifests

Kubernetes manifests organized by environment and purpose.

## Structure

- `base/` - Base k8s resources (applied to both clusters)
  - `namespaces/` - Namespaces: development, develop-01 (shared cluster), production (dedicated cluster)
  - `rbac/` - RBAC policies per namespace
  - `network-policies/` - Network policies for namespace isolation (shared cluster)
  - `ingress-controller/` - Ingress controller per cluster
- `environments/` - Environment-specific overlays
  - `development/` - Deploys to shared non-production cluster
  - `develop-01/` - Deploys to shared non-production cluster
  - `production/` - Deploys to dedicated production cluster
- `jenkins/` - Jenkins k8s resources (deployed to non-production cluster)

