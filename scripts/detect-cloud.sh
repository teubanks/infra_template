#!/bin/bash
# Cloud Provider Detection Utility
# Detects available cloud provider(s) by checking for terragrunt/aws/ or terragrunt/gcp/ directories

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
TERRAGRUNT_DIR="${REPO_ROOT}/terragrunt"

# Check for AWS
if [ -d "${TERRAGRUNT_DIR}/aws" ]; then
    AWS_AVAILABLE=true
else
    AWS_AVAILABLE=false
fi

# Check for GCP
if [ -d "${TERRAGRUNT_DIR}/gcp" ]; then
    GCP_AVAILABLE=true
else
    GCP_AVAILABLE=false
fi

# Detect and output results
detect_cloud() {
    local aws_available=$1
    local gcp_available=$2

    if [ "$aws_available" = true ] && [ "$gcp_available" = true ]; then
        echo "both"
    elif [ "$aws_available" = true ]; then
        echo "aws"
    elif [ "$gcp_available" = true ]; then
        echo "gcp"
    else
        echo "none"
    fi
}

# Main detection
CLOUD_PROVIDER=$(detect_cloud "$AWS_AVAILABLE" "$GCP_AVAILABLE")

# Output functions
is_aws_available() {
    [ "$AWS_AVAILABLE" = true ]
}

is_gcp_available() {
    [ "$GCP_AVAILABLE" = true ]
}

get_cloud_provider() {
    echo "$CLOUD_PROVIDER"
}

# If script is executed directly (not sourced), output the cloud provider
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
    case "${1:-}" in
        --aws-only)
            is_aws_available && exit 0 || exit 1
            ;;
        --gcp-only)
            is_gcp_available && exit 0 || exit 1
            ;;
        --provider)
            get_cloud_provider
            ;;
        *)
            echo "Cloud provider: $CLOUD_PROVIDER"
            echo "AWS available: $AWS_AVAILABLE"
            echo "GCP available: $GCP_AVAILABLE"
            ;;
    esac
fi

