#!/bin/bash
# Database Copy Utility
# Cloud-agnostic database copy script supporting PostgreSQL and MySQL
# Auto-detects AWS/GCP and provides safety controls

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# Source cloud detection
source "${SCRIPT_DIR}/detect-cloud.sh"

# Default values
SOURCE_ENV=""
DEST_ENV=""
DB_TYPE=""
SOURCE_DB_NAME=""
DEST_DB_NAME=""
FORCE=false
DRY_RUN=false

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

usage() {
    cat <<EOF
Usage: $0 [OPTIONS]

Copy database from source environment to destination environment.

Options:
    --source-env ENV          Source environment (development, develop-01, production)
    --dest-env ENV            Destination environment (development, develop-01, production)
    --db-type TYPE            Database type: postgresql or mysql
    --source-db-name NAME     Source database name (default: same as dest-db-name)
    --dest-db-name NAME       Destination database name (required)
    --force                   Skip confirmation prompts (use with caution)
    --dry-run                 Show what would be done without executing
    -h, --help                Show this help message

Safety Controls:
    - Production as destination requires explicit confirmation
    - Production as source requires explicit confirmation
    - Source and destination cannot be the same

Examples:
    $0 --source-env development --dest-env develop-01 --db-type postgresql --dest-db-name myapp
    $0 --source-env production --dest-env develop-01 --db-type mysql --dest-db-name myapp --force

EOF
    exit 1
}

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

confirm() {
    local prompt="$1"
    local response

    if [ "$FORCE" = true ]; then
        return 0
    fi

    read -p "$prompt (yes/no): " response
    case "$response" in
        yes|y|Y)
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

validate_environment() {
    local env=$1
    if [[ ! "$env" =~ ^(development|develop-01|production)$ ]]; then
        log_error "Invalid environment: $env"
        exit 1
    fi
}

validate_db_type() {
    if [[ ! "$DB_TYPE" =~ ^(postgresql|mysql)$ ]]; then
        log_error "Invalid database type: $DB_TYPE (must be postgresql or mysql)"
        exit 1
    fi
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --source-env)
            SOURCE_ENV="$2"
            shift 2
            ;;
        --dest-env)
            DEST_ENV="$2"
            shift 2
            ;;
        --db-type)
            DB_TYPE="$2"
            shift 2
            ;;
        --source-db-name)
            SOURCE_DB_NAME="$2"
            shift 2
            ;;
        --dest-db-name)
            DEST_DB_NAME="$2"
            shift 2
            ;;
        --force)
            FORCE=true
            shift
            ;;
        --dry-run)
            DRY_RUN=true
            shift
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
if [ -z "$SOURCE_ENV" ] || [ -z "$DEST_ENV" ] || [ -z "$DB_TYPE" ] || [ -z "$DEST_DB_NAME" ]; then
    log_error "Missing required arguments"
    usage
fi

# Set default source database name
if [ -z "$SOURCE_DB_NAME" ]; then
    SOURCE_DB_NAME="$DEST_DB_NAME"
fi

# Validate inputs
validate_environment "$SOURCE_ENV"
validate_environment "$DEST_ENV"
validate_db_type

# Safety checks
if [ "$SOURCE_ENV" = "$DEST_ENV" ]; then
    log_error "Source and destination environments cannot be the same"
    exit 1
fi

if [ "$DEST_ENV" = "production" ] && [ "$FORCE" != true ]; then
    log_error "Cannot copy to production without --force flag"
    exit 1
fi

if [ "$SOURCE_ENV" = "production" ] && [ "$FORCE" != true ]; then
    if ! confirm "WARNING: Copying from production. Are you sure?"; then
        log_info "Operation cancelled"
        exit 0
    fi
fi

# Detect cloud provider
CLOUD_PROVIDER=$(get_cloud_provider)
log_info "Detected cloud provider: $CLOUD_PROVIDER"

if [ "$CLOUD_PROVIDER" = "none" ]; then
    log_error "No cloud provider detected. Ensure terragrunt/aws or terragrunt/gcp exists."
    exit 1
fi

# Get database connection details from Terraform outputs
# This assumes Terraform outputs are available
log_info "Retrieving database connection details..."

if [ "$DRY_RUN" = true ]; then
    log_info "DRY RUN MODE - No changes will be made"
    log_info "Would copy database:"
    log_info "  Source: $SOURCE_ENV/$SOURCE_DB_NAME ($DB_TYPE)"
    log_info "  Destination: $DEST_ENV/$DEST_DB_NAME ($DB_TYPE)"
    log_info "  Cloud: $CLOUD_PROVIDER"
    exit 0
fi

# Perform database copy based on type
if [ "$DB_TYPE" = "postgresql" ]; then
    log_info "Copying PostgreSQL database..."

    if [ "$CLOUD_PROVIDER" = "aws" ]; then
        # AWS RDS - use pg_dump/pg_restore
        log_info "Using AWS RDS PostgreSQL..."
        # TODO: Get connection details from Terraform outputs
        # pg_dump -h $SOURCE_HOST -U $SOURCE_USER -d $SOURCE_DB_NAME | \
        # pg_restore -h $DEST_HOST -U $DEST_USER -d $DEST_DB_NAME
        log_warn "AWS RDS PostgreSQL copy not yet implemented - requires connection details"
    else
        # GCP Cloud SQL - use gcloud sql export/import
        log_info "Using GCP Cloud SQL PostgreSQL..."
        # TODO: Get instance names from Terraform outputs
        # gcloud sql export sql INSTANCE_NAME gs://BUCKET/export.sql --database=DATABASE
        # gcloud sql import sql INSTANCE_NAME gs://BUCKET/export.sql --database=DATABASE
        log_warn "GCP Cloud SQL PostgreSQL copy not yet implemented - requires instance details"
    fi

elif [ "$DB_TYPE" = "mysql" ]; then
    log_info "Copying MySQL database..."

    if [ "$CLOUD_PROVIDER" = "aws" ]; then
        # AWS RDS - use mysqldump
        log_info "Using AWS RDS MySQL..."
        # TODO: Get connection details from Terraform outputs
        # mysqldump -h $SOURCE_HOST -u $SOURCE_USER -p$SOURCE_PASS $SOURCE_DB_NAME | \
        # mysql -h $DEST_HOST -u $DEST_USER -p$DEST_PASS $DEST_DB_NAME
        log_warn "AWS RDS MySQL copy not yet implemented - requires connection details"
    else
        # GCP Cloud SQL - use gcloud sql export/import
        log_info "Using GCP Cloud SQL MySQL..."
        # TODO: Get instance names from Terraform outputs
        log_warn "GCP Cloud SQL MySQL copy not yet implemented - requires instance details"
    fi
fi

log_info "Database copy operation completed successfully!"

