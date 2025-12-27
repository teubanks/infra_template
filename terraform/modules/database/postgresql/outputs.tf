# PostgreSQL Module Outputs

output "db_instance_id" {
  description = "Database instance ID"
  value       = var.cloud_provider == "aws" ? aws_db_instance.postgresql[0].id : google_sql_database_instance.postgresql[0].id
}

output "db_instance_endpoint" {
  description = "Database endpoint"
  value       = var.cloud_provider == "aws" ? aws_db_instance.postgresql[0].endpoint : google_sql_database_instance.postgresql[0].connection_name
}

output "db_instance_address" {
  description = "Database address (hostname)"
  value       = var.cloud_provider == "aws" ? aws_db_instance.postgresql[0].address : google_sql_database_instance.postgresql[0].ip_address[0].ip_address
}

output "db_instance_port" {
  description = "Database port"
  value       = var.cloud_provider == "aws" ? aws_db_instance.postgresql[0].port : 5432
}

output "db_name" {
  description = "Database name"
  value       = var.db_name
}

output "db_username" {
  description = "Database master username"
  value       = var.master_username
}

output "db_password" {
  description = "Database master password"
  value       = local.password
  sensitive   = true
}

output "connection_string" {
  description = "Database connection string"
  value       = var.cloud_provider == "aws" ? "postgresql://${var.master_username}:${local.password}@${aws_db_instance.postgresql[0].address}:${aws_db_instance.postgresql[0].port}/${var.db_name}" : "postgresql://${var.master_username}:${local.password}@${google_sql_database_instance.postgresql[0].ip_address[0].ip_address}:5432/${var.db_name}"
  sensitive   = true
}

