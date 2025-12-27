# VPC Module Outputs

output "vpc_id" {
  description = "VPC ID (AWS) or Network name (GCP)"
  value       = var.cloud_provider == "aws" ? aws_vpc.main[0].id : google_compute_network.main[0].name
}

output "vpc_cidr" {
  description = "VPC CIDR block"
  value       = var.vpc_cidr
}

output "public_subnet_ids" {
  description = "List of public subnet IDs"
  value       = var.cloud_provider == "aws" ? aws_subnet.public[*].id : google_compute_subnetwork.public[*].id
}

output "private_subnet_ids" {
  description = "List of private subnet IDs"
  value       = var.cloud_provider == "aws" ? aws_subnet.private[*].id : google_compute_subnetwork.private[*].id
}

output "internet_gateway_id" {
  description = "Internet Gateway ID (AWS only)"
  value       = var.cloud_provider == "aws" ? aws_internet_gateway.main[0].id : null
}

output "nat_gateway_id" {
  description = "NAT Gateway ID (AWS only)"
  value       = var.cloud_provider == "aws" && var.enable_nat_gateway ? aws_nat_gateway.main[0].id : null
}

output "network_name" {
  description = "Network name (GCP only)"
  value       = var.cloud_provider == "gcp" ? google_compute_network.main[0].name : null
}

