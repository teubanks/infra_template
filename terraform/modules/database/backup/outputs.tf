# Backup Module Outputs

output "snapshot_id" {
  description = "Database snapshot ID (AWS only)"
  value       = var.cloud_provider == "aws" ? aws_db_snapshot.manual[0].id : null
}

output "backup_bucket_name" {
  description = "Backup bucket name (GCP only)"
  value       = var.cloud_provider == "gcp" ? google_storage_bucket.sql_backup[0].name : null
}

output "backup_instructions" {
  description = "Instructions for manual backup operations"
  value = var.cloud_provider == "aws" ? <<-EOT
    AWS RDS Backup:
    1. Automated backups are configured on the instance
    2. Manual snapshot created: ${aws_db_snapshot.manual[0].id}
    3. To restore: Use AWS Console or CLI to restore from snapshot
  EOT : <<-EOT
    GCP Cloud SQL Backup:
    1. Automated backups are configured on the instance
    2. Backup bucket: ${google_storage_bucket.sql_backup[0].name}
    3. To export: Use gcloud sql export or Cloud Console
    4. To restore: Use gcloud sql import or Cloud Console
  EOT
}

