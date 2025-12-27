#!/bin/bash
# Generate Multi-Cluster Kubeconfig for Jenkins
# Combines production and non-production cluster kubeconfigs

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# Source cloud detection
source "${SCRIPT_DIR}/detect-cloud.sh"

# Default values
CLOUD_PROVIDER=""
PRODUCTION_CLUSTER_NAME=""
NONPROD_CLUSTER_NAME=""
OUTPUT_FILE=""

usage() {
    cat <<EOF
Usage: $0 [OPTIONS]

Generate multi-cluster kubeconfig for Jenkins.

Options:
    --cloud-provider PROVIDER    Cloud provider: aws or gcp (required)
    --production-cluster NAME    Production cluster name (required)
    --nonprod-cluster NAME       Non-production cluster name (required)
    --output FILE                Output file path (default: kubeconfig)
    -h, --help                   Show this help message

Examples:
    $0 --cloud-provider aws --production-cluster production-cluster --nonprod-cluster nonprod-cluster
    $0 --cloud-provider gcp --production-cluster production-cluster --nonprod-cluster nonprod-cluster --output /tmp/kubeconfig

EOF
    exit 1
}

while [[ $# -gt 0 ]]; do
    case $1 in
        --cloud-provider)
            CLOUD_PROVIDER="$2"
            shift 2
            ;;
        --production-cluster)
            PRODUCTION_CLUSTER_NAME="$2"
            shift 2
            ;;
        --nonprod-cluster)
            NONPROD_CLUSTER_NAME="$2"
            shift 2
            ;;
        --output)
            OUTPUT_FILE="$2"
            shift 2
            ;;
        -h|--help)
            usage
            ;;
        *)
            echo "Unknown option: $1"
            usage
            ;;
    esac
done

# Validate required arguments
if [ -z "$CLOUD_PROVIDER" ] || [ -z "$PRODUCTION_CLUSTER_NAME" ] || [ -z "$NONPROD_CLUSTER_NAME" ]; then
    echo "Error: All arguments are required"
    usage
fi

# Validate cloud provider
if [ "$CLOUD_PROVIDER" != "aws" ] && [ "$CLOUD_PROVIDER" != "gcp" ]; then
    echo "Error: cloud-provider must be 'aws' or 'gcp'"
    exit 1
fi

OUTPUT_FILE="${OUTPUT_FILE:-kubeconfig}"

echo "Generating multi-cluster kubeconfig..."
echo "  Cloud Provider: $CLOUD_PROVIDER"
echo "  Production Cluster: $PRODUCTION_CLUSTER_NAME"
echo "  Non-Production Cluster: $NONPROD_CLUSTER_NAME"
echo "  Output: $OUTPUT_FILE"

# Get cluster information
if [ "$CLOUD_PROVIDER" = "aws" ]; then
    # Get production cluster info
    PROD_ENDPOINT=$(aws eks describe-cluster --name "$PRODUCTION_CLUSTER_NAME" --query 'cluster.endpoint' --output text 2>/dev/null || echo "")
    PROD_CA=$(aws eks describe-cluster --name "$PRODUCTION_CLUSTER_NAME" --query 'cluster.certificateAuthority.data' --output text 2>/dev/null || echo "")

    # Get nonprod cluster info
    NONPROD_ENDPOINT=$(aws eks describe-cluster --name "$NONPROD_CLUSTER_NAME" --query 'cluster.endpoint' --output text 2>/dev/null || echo "")
    NONPROD_CA=$(aws eks describe-cluster --name "$NONPROD_CLUSTER_NAME" --query 'cluster.certificateAuthority.data' --output text 2>/dev/null || echo "")

    EXEC_COMMAND="aws"
    EXEC_ARGS_PRODUCTION='["eks", "get-token", "--cluster-name", "'"$PRODUCTION_CLUSTER_NAME"'"]'
    EXEC_ARGS_NONPROD='["eks", "get-token", "--cluster-name", "'"$NONPROD_CLUSTER_NAME"'"]'
else
    # GCP - get cluster info
    PROD_ENDPOINT=$(gcloud container clusters describe "$PRODUCTION_CLUSTER_NAME" --format="value(endpoint)" 2>/dev/null || echo "")
    PROD_CA=$(gcloud container clusters describe "$PRODUCTION_CLUSTER_NAME" --format="value(masterAuth.clusterCaCertificate)" 2>/dev/null || echo "")

    NONPROD_ENDPOINT=$(gcloud container clusters describe "$NONPROD_CLUSTER_NAME" --format="value(endpoint)" 2>/dev/null || echo "")
    NONPROD_CA=$(gcloud container clusters describe "$NONPROD_CLUSTER_NAME" --format="value(masterAuth.clusterCaCertificate)" 2>/dev/null || echo "")

    EXEC_COMMAND="gke-gcloud-auth-plugin"
    EXEC_ARGS_PRODUCTION='[]'
    EXEC_ARGS_NONPROD='[]'
fi

# Generate kubeconfig
cat > "$OUTPUT_FILE" <<EOF
apiVersion: v1
kind: Config
preferences: {}
clusters:
- cluster:
    certificate-authority-data: ${PROD_CA}
    server: ${PROD_ENDPOINT}
  name: production-cluster
- cluster:
    certificate-authority-data: ${NONPROD_CA}
    server: ${NONPROD_ENDPOINT}
  name: nonprod-cluster
contexts:
- context:
    cluster: production-cluster
    user: production-user
  name: production
- context:
    cluster: nonprod-cluster
    user: nonprod-user
  name: nonprod
current-context: nonprod
users:
- name: production-user
  user:
    exec:
      apiVersion: client.authentication.k8s.io/v1beta1
      command: ${EXEC_COMMAND}
      args: ${EXEC_ARGS_PRODUCTION}
- name: nonprod-user
  user:
    exec:
      apiVersion: client.authentication.k8s.io/v1beta1
      command: ${EXEC_COMMAND}
      args: ${EXEC_ARGS_NONPROD}
EOF

echo ""
echo "Kubeconfig generated successfully!"
echo "To apply to Kubernetes:"
echo "  kubectl create secret generic jenkins-kubeconfig --from-file=kubeconfig=$OUTPUT_FILE -n jenkins"

