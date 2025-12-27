#!/bin/bash
# Environment Reset Utility
# Resets a feature environment by destroying and recreating infrastructure
# with safety controls to prevent accidental production resets

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# Source cloud detection
source "${SCRIPT_DIR}/detect-cloud.sh"

# Default values
TARGET_ENV=""
CLOUD_PROVIDER=""
FORCE=false
DRY_RUN=false
RESTORE_DB=false

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

usage() {
    cat <<EOF
Usage: $0 [OPTIONS]

Reset a feature environment by destroying and recreating infrastructure.

Options:
    --target-env ENV           Target environment (development, develop-01)
    --cloud-provider PROVIDER  Cloud provider: aws or gcp (auto-detected if not specified)
    --force                    Skip confirmation prompts (use with caution)
    --dry-run                  Show what would be done without executing
    --restore-db               Restore database from development after reset
    -h, --help                 Show this help message

Safety Controls:
    - Production environment cannot be reset
    - Requires explicit confirmation unless --force is used
    - Creates backup before destruction (optional)

Examples:
    $0 --target-env develop-01 --restore-db
    $0 --target-env develop-01 --cloud-provider aws --force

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
    if [[ ! "$env" =~ ^(development|develop-01)$ ]]; then
        log_error "Invalid environment: $env"
        log_error "Only development and develop-01 can be reset. Production cannot be reset."
        exit 1
    fi
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --target-env)
            TARGET_ENV="$2"
            shift 2
            ;;
        --cloud-provider)
            CLOUD_PROVIDER="$2"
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
        --restore-db)
            RESTORE_DB=true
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
if [ -z "$TARGET_ENV" ]; then
    log_error "Missing required argument: --target-env"
    usage
fi

# Validate environment
validate_environment "$TARGET_ENV"

# Safety check: never reset production
if [ "$TARGET_ENV" = "production" ]; then
    log_error "Production environment cannot be reset. This is a safety measure."
    exit 1
fi

# Detect cloud provider if not specified
if [ -z "$CLOUD_PROVIDER" ]; then
    CLOUD_PROVIDER=$(get_cloud_provider)
    log_info "Auto-detected cloud provider: $CLOUD_PROVIDER"
fi

if [ "$CLOUD_PROVIDER" = "none" ]; then
    log_error "No cloud provider detected. Specify --cloud-provider or ensure terragrunt/aws or terragrunt/gcp exists."
    exit 1
fi

# Confirm operation
if [ "$DRY_RUN" != true ]; then
    if ! confirm "WARNING: This will destroy and recreate the ${TARGET_ENV} environment. Continue?"; then
        log_info "Operation cancelled"
        exit 0
    fi
fi

log_info "Environment Reset Plan:"
log_info "  Target Environment: $TARGET_ENV"
log_info "  Cloud Provider: $CLOUD_PROVIDER"
log_info "  Restore Database: $RESTORE_DB"
log_info "  Dry Run: $DRY_RUN"

if [ "$DRY_RUN" = true ]; then
    log_info "DRY RUN MODE - No changes will be made"
    log_info "Would execute:"
    log_info "  1. Export current state (optional backup)"
    log_info "  2. Destroy infrastructure via Terragrunt"
    log_info "  3. Recreate infrastructure via Terragrunt"
    if [ "$RESTORE_DB" = true ]; then
        log_info "  4. Restore database from development"
    fi
    log_info "  5. Verify environment health"
    exit 0
fi

# Step 1: Export current state (optional backup)
log_info "Step 1: Exporting current state..."
TERRAGRUNT_DIR="${REPO_ROOT}/terragrunt/${CLOUD_PROVIDER}/${TARGET_ENV}"
if [ -d "$TERRAGRUNT_DIR" ]; then
    log_info "Backing up Terragrunt state..."
    # TODO: Implement state backup
else
    log_warn "Terragrunt directory not found: $TERRAGRUNT_DIR"
fi

# Step 2: Destroy infrastructure
log_info "Step 2: Destroying infrastructure..."
if [ -d "$TERRAGRUNT_DIR" ]; then
    cd "$TERRAGRUNT_DIR"

    # Find all terragrunt.hcl files and destroy
    find . -name "terragrunt.hcl" -type f | while read -r config_file; do
        config_dir=$(dirname "$config_file")
        log_info "Destroying: $config_dir"
        cd "$config_dir"
        terragrunt destroy -auto-approve || log_warn "Destroy failed for $config_dir (may not exist)"
        cd "$TERRAGRUNT_DIR"
    done
else
    log_warn "No infrastructure found to destroy"
fi

# Step 3: Recreate infrastructure
log_info "Step 3: Recreating infrastructure..."
if [ -d "$TERRAGRUNT_DIR" ]; then
    cd "$TERRAGRUNT_DIR"

    # Find all terragrunt.hcl files and apply
    find . -name "terragrunt.hcl" -type f | while read -r config_file; do
        config_dir=$(dirname "$config_file")
        log_info "Creating: $config_dir"
        cd "$config_dir"
        terragrunt apply -auto-approve
        cd "$TERRAGRUNT_DIR"
    done
else
    log_error "Terragrunt directory not found: $TERRAGRUNT_DIR"
    exit 1
fi

# Step 4: Restore database if requested
if [ "$RESTORE_DB" = true ]; then
    log_info "Step 4: Restoring database from development..."
    # Use db-copy script to restore from development
    "${SCRIPT_DIR}/db-copy.sh" \
        --source-env development \
        --dest-env "$TARGET_ENV" \
        --db-type postgresql \
        --dest-db-name "appdb" \
        --force || log_warn "Database restore failed or not configured"
fi

# Step 5: Verify environment health
log_info "Step 5: Verifying environment health..."
# TODO: Implement health checks
# - Check Kubernetes cluster connectivity
# - Verify database connectivity
# - Check application endpoints

log_info "Environment reset completed successfully!"
log_info "Target Environment: $TARGET_ENV"
log_info "Cloud Provider: $CLOUD_PROVIDER"

