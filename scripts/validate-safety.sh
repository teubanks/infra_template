#!/bin/bash
# Safety Validation Utility
# Provides validation functions for operational scripts

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_error() {
    echo -e "${RED}[ERROR]${NC} $1" >&2
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

# Validate environment name
validate_environment() {
    local env=$1
    if [[ ! "$env" =~ ^(development|develop-01|production)$ ]]; then
        log_error "Invalid environment: $env"
        log_error "Must be one of: development, develop-01, production"
        return 1
    fi
    return 0
}

# Check if environment is production
is_production() {
    local env=$1
    [ "$env" = "production" ]
}

# Validate source and destination are different
validate_different_environments() {
    local source=$1
    local dest=$2

    if [ "$source" = "$dest" ]; then
        log_error "Source and destination environments cannot be the same"
        return 1
    fi
    return 0
}

# Validate production write operations
validate_production_write() {
    local env=$1
    local operation=$2
    local force=${3:-false}

    if is_production "$env"; then
        if [ "$force" != "true" ]; then
            log_error "Cannot ${operation} to production without --force flag"
            log_error "This is a safety measure to prevent accidental production modifications"
            return 1
        else
            log_warn "WARNING: ${operation} to production with --force flag"
        fi
    fi
    return 0
}

# Validate production source operations
validate_production_source() {
    local env=$1
    local operation=$2
    local force=${3:-false}

    if is_production "$env"; then
        if [ "$force" != "true" ]; then
            log_warn "WARNING: ${operation} from production database"
            log_warn "This operation will read from production. Ensure this is intentional."
            return 2  # Return 2 to indicate warning but not error
        fi
    fi
    return 0
}

# Validate environment reset target
validate_reset_target() {
    local env=$1

    if is_production "$env"; then
        log_error "Production environment cannot be reset"
        log_error "This is a safety measure to prevent accidental production destruction"
        return 1
    fi

    if [[ ! "$env" =~ ^(development|develop-01)$ ]]; then
        log_error "Invalid reset target: $env"
        log_error "Only development and develop-01 environments can be reset"
        return 1
    fi
    return 0
}

# Confirm operation with user
confirm_operation() {
    local prompt=$1
    local force=${2:-false}

    if [ "$force" = "true" ]; then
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

# Validate database type
validate_database_type() {
    local db_type=$1

    if [[ ! "$db_type" =~ ^(postgresql|mysql)$ ]]; then
        log_error "Invalid database type: $db_type"
        log_error "Must be one of: postgresql, mysql"
        return 1
    fi
    return 0
}

# Validate required parameters
validate_required() {
    local param_name=$1
    local param_value=$2

    if [ -z "$param_value" ]; then
        log_error "Required parameter missing: $param_name"
        return 1
    fi
    return 0
}

# Example usage in scripts:
# source validate-safety.sh
# validate_environment "$ENV" || exit 1
# validate_production_write "$DEST_ENV" "copy database" "$FORCE" || exit 1

