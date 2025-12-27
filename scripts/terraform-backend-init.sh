#!/bin/bash
# Terraform Backend Initialization Script
# Initializes Terraform backend for the specified cloud provider and environment

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# Source cloud detection
source "${SCRIPT_DIR}/detect-cloud.sh"

# Default values
CLOUD_PROVIDER=""
ENVIRONMENT=""
REGION=""
PROJECT_NAME=""

# Parse arguments
usage() {
    cat <<EOF
Usage: $0 [OPTIONS]

Initialize Terraform backend for cloud provider and environment.

Options:
    --cloud-provider PROVIDER    Cloud provider: aws or gcp (required)
    --environment ENV             Environment: development, develop-01, or production (required)
    --region REGION              AWS region or GCP region (required)
    --project-name NAME          Project name for resource naming (required)
    -h, --help                   Show this help message

Examples:
    $0 --cloud-provider aws --environment production --region us-west-2 --project-name myproject
    $0 --cloud-provider gcp --environment development --region us-central1 --project-name myproject

EOF
    exit 1
}

while [[ $# -gt 0 ]]; do
    case $1 in
        --cloud-provider)
            CLOUD_PROVIDER="$2"
            shift 2
            ;;
        --environment)
            ENVIRONMENT="$2"
            shift 2
            ;;
        --region)
            REGION="$2"
            shift 2
            ;;
        --project-name)
            PROJECT_NAME="$2"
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
if [ -z "$CLOUD_PROVIDER" ] || [ -z "$ENVIRONMENT" ] || [ -z "$REGION" ] || [ -z "$PROJECT_NAME" ]; then
    echo "Error: All arguments are required"
    usage
fi

# Validate cloud provider
if [ "$CLOUD_PROVIDER" != "aws" ] && [ "$CLOUD_PROVIDER" != "gcp" ]; then
    echo "Error: cloud-provider must be 'aws' or 'gcp'"
    exit 1
fi

# Validate environment
if [[ ! "$ENVIRONMENT" =~ ^(development|develop-01|production)$ ]]; then
    echo "Error: environment must be 'development', 'develop-01', or 'production'"
    exit 1
fi

# Check if cloud provider is available
if [ "$CLOUD_PROVIDER" = "aws" ] && ! is_aws_available; then
    echo "Error: AWS not available (terragrunt/aws/ directory not found)"
    exit 1
fi

if [ "$CLOUD_PROVIDER" = "gcp" ] && ! is_gcp_available; then
    echo "Error: GCP not available (terragrunt/gcp/ directory not found)"
    exit 1
fi

echo "Initializing Terraform backend..."
echo "  Cloud Provider: $CLOUD_PROVIDER"
echo "  Environment: $ENVIRONMENT"
echo "  Region: $REGION"
echo "  Project Name: $PROJECT_NAME"

# Create temporary Terraform configuration
TEMP_DIR=$(mktemp -d)
trap "rm -rf $TEMP_DIR" EXIT

cat > "$TEMP_DIR/main.tf" <<EOF
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

module "backend" {
  source = "${REPO_ROOT}/terraform/modules/storage/backend"

  cloud_provider = "$CLOUD_PROVIDER"
  project_name   = "$PROJECT_NAME"
  environment    = "$ENVIRONMENT"
  region         = "$REGION"
}
EOF

cd "$TEMP_DIR"

# Initialize and apply
terraform init
terraform apply -auto-approve

# Get backend configuration
BACKEND_CONFIG=$(terraform output -json backend_config | jq -r '.')

echo ""
echo "Backend initialized successfully!"
echo ""
echo "Add this to your terragrunt.hcl files:"
echo ""
if [ "$CLOUD_PROVIDER" = "aws" ]; then
    BUCKET_NAME=$(terraform output -raw bucket_name)
    LOCK_TABLE=$(terraform output -raw lock_table_name)
    cat <<EOF
terraform {
  backend "s3" {
    bucket         = "$BUCKET_NAME"
    key            = "terraform.tfstate"
    region         = "$REGION"
    dynamodb_table = "$LOCK_TABLE"
    encrypt        = true
  }
}
EOF
else
    BUCKET_NAME=$(terraform output -raw bucket_name)
    cat <<EOF
terraform {
  backend "gcs" {
    bucket = "$BUCKET_NAME"
    prefix = "terraform/state"
  }
}
EOF
fi

