# GKE Module Outputs

output "cluster_id" {
  description = "GKE cluster ID"
  value       = google_container_cluster.main.id
}

output "cluster_name" {
  description = "GKE cluster name"
  value       = google_container_cluster.main.name
}

output "cluster_endpoint" {
  description = "Endpoint for GKE control plane"
  value       = google_container_cluster.main.endpoint
}

output "cluster_location" {
  description = "GKE cluster location"
  value       = google_container_cluster.main.location
}

output "cluster_ca_certificate" {
  description = "Base64 encoded certificate data required to communicate with the cluster"
  value       = google_container_cluster.main.master_auth[0].cluster_ca_certificate
}

output "kubeconfig" {
  description = "kubectl config file contents"
  value       = <<-EOT
apiVersion: v1
clusters:
- cluster:
    certificate-authority-data: ${google_container_cluster.main.master_auth[0].cluster_ca_certificate}
    server: https://${google_container_cluster.main.endpoint}
  name: ${google_container_cluster.main.name}
contexts:
- context:
    cluster: ${google_container_cluster.main.name}
    user: ${google_container_cluster.main.name}
  name: ${google_container_cluster.main.name}
current-context: ${google_container_cluster.main.name}
kind: Config
preferences: {}
users:
- name: ${google_container_cluster.main.name}
  user:
    exec:
      apiVersion: client.authentication.k8s.io/v1beta1
      command: gke-gcloud-auth-plugin
      installHint: Install gke-gcloud-auth-plugin for use with kubectl by following
        https://cloud.google.com/blog/products/containers-kubernetes/kubectl-auth-changes-in-gke
      provideClusterInfo: true
EOT
  sensitive = true
}

output "node_pool_id" {
  description = "Node pool ID"
  value       = google_container_node_pool.main.id
}

output "node_pool_name" {
  description = "Node pool name"
  value       = google_container_node_pool.main.name
}

