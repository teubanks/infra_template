#!/bin/bash
# Environment Isolation Validation Script
# Validates that environments are properly isolated

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# Source cloud detection
source "${SCRIPT_DIR}/detect-cloud.sh"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

PASSED=0
FAILED=0

log_pass() {
    echo -e "${GREEN}[PASS]${NC} $1"
    ((PASSED++))
}

log_fail() {
    echo -e "${RED}[FAIL]${NC} $1"
    ((FAILED++))
}

log_info() {
    echo -e "${YELLOW}[INFO]${NC} $1"
}

# Detect cloud provider
CLOUD_PROVIDER=$(get_cloud_provider)

if [ "$CLOUD_PROVIDER" = "none" ]; then
    log_fail "No cloud provider detected"
    exit 1
fi

log_info "Validating environment isolation for: $CLOUD_PROVIDER"
echo ""

# Test 1: VPC Isolation
test_vpc_isolation() {
    log_info "Test 1: VPC Isolation"

    if [ "$CLOUD_PROVIDER" = "aws" ]; then
        # Check that each environment has separate VPC
        for env in development develop-01 production; do
            if [ -f "${REPO_ROOT}/terragrunt/${CLOUD_PROVIDER}/${env}/vpc/terragrunt.hcl" ]; then
                log_pass "VPC configuration exists for $env"
            else
                log_fail "VPC configuration missing for $env"
            fi
        done
    else
        # GCP - check VPC networks
        for env in development develop-01 production; do
            if [ -f "${REPO_ROOT}/terragrunt/${CLOUD_PROVIDER}/${env}/vpc/terragrunt.hcl" ]; then
                log_pass "VPC configuration exists for $env"
            else
                log_fail "VPC configuration missing for $env"
            fi
        done
    fi
    echo ""
}

# Test 2: Database Isolation
test_database_isolation() {
    log_info "Test 2: Database Isolation"

    for env in development develop-01 production; do
        db_config="${REPO_ROOT}/terragrunt/${CLOUD_PROVIDER}/${env}/database/postgresql/terragrunt.hcl"
        if [ -f "$db_config" ]; then
            # Check that database is in private subnet
            if grep -q "publicly_accessible.*false" "$db_config" 2>/dev/null; then
                log_pass "Database for $env is not publicly accessible"
            else
                log_fail "Database for $env may be publicly accessible"
            fi

            # Check deletion protection for production
            if [ "$env" = "production" ]; then
                if grep -q "deletion_protection\|skip_final_snapshot.*false" "$db_config" 2>/dev/null; then
                    log_pass "Production database has deletion protection"
                else
                    log_fail "Production database may not have deletion protection"
                fi
            fi
        else
            log_fail "Database configuration missing for $env"
        fi
    done
    echo ""
}

# Test 3: Kubernetes Cluster Isolation
test_kubernetes_isolation() {
    log_info "Test 3: Kubernetes Cluster Isolation"

    # Production should have dedicated cluster
    prod_cluster="${REPO_ROOT}/terragrunt/${CLOUD_PROVIDER}/production/kubernetes/terragrunt.hcl"
    if [ -f "$prod_cluster" ]; then
        log_pass "Production has dedicated Kubernetes cluster"
    else
        log_fail "Production Kubernetes cluster configuration missing"
    fi

    # Non-production should share cluster
    nonprod_cluster="${REPO_ROOT}/terragrunt/${CLOUD_PROVIDER}/nonprod/kubernetes/terragrunt.hcl"
    if [ -f "$nonprod_cluster" ]; then
        log_pass "Non-production environments share Kubernetes cluster"
    else
        log_fail "Non-production Kubernetes cluster configuration missing"
    fi

    # Check namespace isolation
    for env in development develop-01; do
        namespace_file="${REPO_ROOT}/kubernetes/base/namespaces/${env}.yaml"
        if [ -f "$namespace_file" ]; then
            log_pass "Namespace configuration exists for $env"
        else
            log_fail "Namespace configuration missing for $env"
        fi
    done

    # Check network policies
    for env in development develop-01; do
        network_policy="${REPO_ROOT}/kubernetes/base/network-policies/${env}-isolation.yaml"
        if [ -f "$network_policy" ]; then
            log_pass "Network policy exists for $env namespace"
        else
            log_fail "Network policy missing for $env namespace"
        fi
    done
    echo ""
}

# Test 4: RBAC Isolation
test_rbac_isolation() {
    log_info "Test 4: RBAC Isolation"

    for env in development develop-01 production; do
        rbac_file="${REPO_ROOT}/kubernetes/base/rbac/${env}-serviceaccount.yaml"
        if [ -f "$rbac_file" ]; then
            # Check that RBAC is namespace-scoped
            if grep -q "namespace: $env" "$rbac_file" 2>/dev/null; then
                log_pass "RBAC is namespace-scoped for $env"
            else
                log_fail "RBAC may not be properly scoped for $env"
            fi
        else
            log_fail "RBAC configuration missing for $env"
        fi
    done
    echo ""
}

# Test 5: Security Group/Firewall Rules
test_security_rules() {
    log_info "Test 5: Security Group/Firewall Rules"

    # Check that databases have restricted access
    for env in development develop-01 production; do
        db_config="${REPO_ROOT}/terragrunt/${CLOUD_PROVIDER}/${env}/database/postgresql/terragrunt.hcl"
        if [ -f "$db_config" ]; then
            # Check for allowed_cidr_blocks or similar restrictions
            if grep -q "allowed_cidr_blocks\|authorized_networks" "$db_config" 2>/dev/null; then
                log_pass "Database access restrictions configured for $env"
            else
                log_fail "Database access may not be restricted for $env"
            fi
        fi
    done
    echo ""
}

# Test 6: Terraform State Isolation
test_state_isolation() {
    log_info "Test 6: Terraform State Isolation"

    # Each environment should have separate state
    for env in development develop-01 production; do
        env_dir="${REPO_ROOT}/terragrunt/${CLOUD_PROVIDER}/${env}"
        if [ -d "$env_dir" ]; then
            # Check for backend configuration
            if find "$env_dir" -name "terragrunt.hcl" -type f | grep -q .; then
                log_pass "Terraform configuration exists for $env"
            else
                log_fail "Terraform configuration missing for $env"
            fi
        else
            log_fail "Environment directory missing for $env"
        fi
    done
    echo ""
}

# Run all tests
main() {
    echo "=========================================="
    echo "Environment Isolation Validation"
    echo "=========================================="
    echo ""

    test_vpc_isolation
    test_database_isolation
    test_kubernetes_isolation
    test_rbac_isolation
    test_security_rules
    test_state_isolation

    echo "=========================================="
    echo "Validation Summary"
    echo "=========================================="
    echo "Passed: $PASSED"
    echo "Failed: $FAILED"
    echo ""

    if [ $FAILED -eq 0 ]; then
        log_pass "All isolation checks passed!"
        exit 0
    else
        log_fail "Some isolation checks failed. Review the output above."
        exit 1
    fi
}

main

