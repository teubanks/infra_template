# Operational Scripts

Utility scripts for infrastructure operations.

## Scripts

- `detect-cloud.sh` - Cloud provider detection utility
- `db-copy.sh` - Database copy utility (auto-detects AWS/GCP)
- `env-reset.sh` - Environment reset utility (auto-detects AWS/GCP)
- `terraform-backend-init.sh` - Backend initialization (cloud-agnostic)

All scripts auto-detect the available cloud provider(s) by checking for `terragrunt/aws/` or `terragrunt/gcp/` directories.

