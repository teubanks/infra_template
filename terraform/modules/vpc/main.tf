# VPC/Networking Module
# Cloud-agnostic VPC module supporting AWS and GCP

terraform {
  required_version = ">= 1.5"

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

# Variables
variable "cloud_provider" {
  description = "Cloud provider: 'aws' or 'gcp'"
  type        = string
  validation {
    condition     = contains(["aws", "gcp"], var.cloud_provider)
    error_message = "cloud_provider must be 'aws' or 'gcp'"
  }
}

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment name (development, develop-01, production)"
  type        = string
}

variable "region" {
  description = "AWS region or GCP region"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "List of availability zones"
  type        = list(string)
  default     = []
}

variable "enable_nat_gateway" {
  description = "Enable NAT Gateway for private subnets (AWS) or Cloud NAT (GCP)"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Additional tags/labels"
  type        = map(string)
  default     = {}
}

# AWS VPC Resources
data "aws_availability_zones" "available" {
  count = var.cloud_provider == "aws" ? 1 : 0
  state = "available"
}

locals {
  aws_azs = length(var.availability_zones) > 0 ? var.availability_zones : slice(data.aws_availability_zones.available[0].names, 0, 3)
  gcp_azs = length(var.availability_zones) > 0 ? var.availability_zones : ["${var.region}-a", "${var.region}-b", "${var.region}-c"]

  common_tags = merge(
    {
      Environment = var.environment
      ManagedBy   = "terraform"
      Project     = var.project_name
    },
    var.tags
  )
}

# AWS VPC
resource "aws_vpc" "main" {
  count            = var.cloud_provider == "aws" ? 1 : 0
  cidr_block       = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-vpc-${var.environment}"
    }
  )
}

# AWS Internet Gateway
resource "aws_internet_gateway" "main" {
  count  = var.cloud_provider == "aws" ? 1 : 0
  vpc_id = aws_vpc.main[0].id

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-igw-${var.environment}"
    }
  )
}

# AWS Subnets
resource "aws_subnet" "public" {
  count             = var.cloud_provider == "aws" ? length(local.aws_azs) : 0
  vpc_id            = aws_vpc.main[0].id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, count.index)
  availability_zone = local.aws_azs[count.index]
  map_public_ip_on_launch = true

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-public-subnet-${count.index + 1}-${var.environment}"
      Type = "public"
    }
  )
}

resource "aws_subnet" "private" {
  count             = var.cloud_provider == "aws" ? length(local.aws_azs) : 0
  vpc_id            = aws_vpc.main[0].id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, count.index + 10)
  availability_zone = local.aws_azs[count.index]
  map_public_ip_on_launch = false

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-private-subnet-${count.index + 1}-${var.environment}"
      Type = "private"
    }
  )
}

# AWS Route Tables
resource "aws_route_table" "public" {
  count  = var.cloud_provider == "aws" ? 1 : 0
  vpc_id = aws_vpc.main[0].id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main[0].id
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-public-rt-${var.environment}"
    }
  )
}

resource "aws_route_table_association" "public" {
  count          = var.cloud_provider == "aws" ? length(aws_subnet.public) : 0
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public[0].id
}

# AWS NAT Gateway
resource "aws_eip" "nat" {
  count  = var.cloud_provider == "aws" && var.enable_nat_gateway ? 1 : 0
  domain = "vpc"

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-nat-eip-${var.environment}"
    }
  )
}

resource "aws_nat_gateway" "main" {
  count         = var.cloud_provider == "aws" && var.enable_nat_gateway ? 1 : 0
  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.public[0].id

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-nat-${var.environment}"
    }
  )
}

resource "aws_route_table" "private" {
  count  = var.cloud_provider == "aws" && var.enable_nat_gateway ? 1 : 0
  vpc_id = aws_vpc.main[0].id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.main[0].id
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-private-rt-${var.environment}"
    }
  )
}

resource "aws_route_table_association" "private" {
  count          = var.cloud_provider == "aws" && var.enable_nat_gateway ? length(aws_subnet.private) : 0
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[0].id
}

# GCP VPC Network
resource "google_compute_network" "main" {
  count                 = var.cloud_provider == "gcp" ? 1 : 0
  name                  = "${var.project_name}-vpc-${var.environment}"
  auto_create_subnetworks = false
  project               = var.project_name

  labels = local.common_tags
}

# GCP Subnets
resource "google_compute_subnetwork" "public" {
  count         = var.cloud_provider == "gcp" ? length(local.gcp_azs) : 0
  name          = "${var.project_name}-public-subnet-${count.index + 1}-${var.environment}"
  ip_cidr_range = cidrsubnet(var.vpc_cidr, 8, count.index)
  region        = var.region
  network       = google_compute_network.main[0].id
  project       = var.project_name

  labels = merge(
    local.common_tags,
    {
      type = "public"
    }
  )
}

resource "google_compute_subnetwork" "private" {
  count         = var.cloud_provider == "gcp" ? length(local.gcp_azs) : 0
  name          = "${var.project_name}-private-subnet-${count.index + 1}-${var.environment}"
  ip_cidr_range = cidrsubnet(var.vpc_cidr, 8, count.index + 10)
  region        = var.region
  network       = google_compute_network.main[0].id
  project       = var.project_name
  private_ip_google_access = true

  labels = merge(
    local.common_tags,
    {
      type = "private"
    }
  )
}

# GCP Cloud Router and NAT
resource "google_compute_router" "main" {
  count   = var.cloud_provider == "gcp" && var.enable_nat_gateway ? 1 : 0
  name    = "${var.project_name}-router-${var.environment}"
  region  = var.region
  network = google_compute_network.main[0].id
  project = var.project_name

  bgp {
    asn = 64514
  }
}

resource "google_compute_router_nat" "main" {
  count                              = var.cloud_provider == "gcp" && var.enable_nat_gateway ? 1 : 0
  name                               = "${var.project_name}-nat-${var.environment}"
  router                             = google_compute_router.main[0].name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
  project                            = var.project_name
}

