terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

variable "aws_region" {
  description = "AWS region in which to create the database."
  type        = string
  default     = "us-east-1"
}

variable "db_username" {
  description = "Master username for the PostgreSQL database."
  type        = string
  default     = "dbadmin"
}

variable "client_cidr" {
  description = "Optional IPv4 CIDR allowed to connect to PostgreSQL, for example your office IP with /32."
  type        = string
  default     = null
}

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  availability_zones   = slice(data.aws_availability_zones.available.names, 0, 2)
  private_subnet_cidrs = ["10.0.1.0/24", "10.0.2.0/24"]
}

resource "aws_vpc" "rds" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "terraform-rds-vpc"
  }
}

resource "aws_subnet" "rds" {
  count                   = length(local.availability_zones)
  vpc_id                  = aws_vpc.rds.id
  cidr_block              = local.private_subnet_cidrs[count.index]
  availability_zone       = local.availability_zones[count.index]
  map_public_ip_on_launch = false

  tags = {
    Name = "terraform-rds-private-${count.index + 1}"
  }
}

resource "aws_security_group" "rds" {
  name_prefix = "terraform-rds-"
  description = "Controls access to the private PostgreSQL database."
  vpc_id      = aws_vpc.rds.id

  dynamic "ingress" {
    for_each = var.client_cidr == null ? [] : [var.client_cidr]
    content {
      description = "PostgreSQL access from the configured client CIDR"
      from_port   = 5432
      to_port     = 5432
      protocol    = "tcp"
      cidr_blocks = [ingress.value]
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "terraform-rds-security-group"
  }
}

resource "aws_db_subnet_group" "rds" {
  name_prefix = "terraform-rds-"
  description = "Private subnets in separate availability zones for RDS."
  subnet_ids  = aws_subnet.rds[*].id

  tags = {
    Name = "terraform-rds-subnet-group"
  }
}

resource "aws_db_instance" "postgres" {
  identifier                  = "terraform-rds-postgres"
  engine                      = "postgres"
  instance_class              = "db.t3.micro"
  allocated_storage           = 20
  max_allocated_storage       = 100
  db_name                     = "appdb"
  username                    = var.db_username
  manage_master_user_password = true
  port                        = 5432
  multi_az                    = true
  publicly_accessible         = false
  storage_encrypted           = true
  backup_retention_period     = 7
  auto_minor_version_upgrade  = true
  apply_immediately           = false
  skip_final_snapshot         = true
  vpc_security_group_ids      = [aws_security_group.rds.id]
  db_subnet_group_name        = aws_db_subnet_group.rds.name

  tags = {
    Name = "terraform-rds-postgres"
  }
}

output "db_master_user_secret_arn" {
  description = "ARN of the AWS Secrets Manager secret containing the RDS master credentials."
  value       = aws_db_instance.postgres.master_user_secret[0].secret_arn
}

