terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

data "aws_region" "oregon" {}

resource "aws_vpc" "monitoring_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "lks-monitoring-vpc" }
}

resource "aws_subnet" "private_1a" {
  vpc_id            = aws_vpc.monitoring_vpc.id
  cidr_block        = "10.1.1.0/24"
  availability_zone = "us-west-2a"
  tags              = { Name = "lks-monitoring-private-1a" }
}

resource "aws_subnet" "private_1b" {
  vpc_id            = aws_vpc.monitoring_vpc.id
  cidr_block        = "10.1.2.0/24"
  availability_zone = "us-west-2b"
  tags              = { Name = "lks-monitoring-private-1b" }
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.monitoring_vpc.id
  tags   = { Name = "lks-monitoring-rt" }
}

resource "aws_route_table_association" "private_1a" {
  subnet_id      = aws_subnet.private_1a.id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "private_1b" {
  subnet_id      = aws_subnet.private_1b.id
  route_table_id = aws_route_table.private.id
}

resource "aws_security_group" "vpce" {
  name        = "lks-monitoring-vpce-sg"
  description = "Security Group for Interface Endpoints"
  vpc_id      = aws_vpc.monitoring_vpc.id

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [aws_vpc.monitoring_vpc.cidr_block]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

locals {
  endpoints = [
    "ssm",
    "ssmmessages",
    "ec2messages",
    "logs",
    "ecr.api",
    "ecr.dkr",
    "ecs",
    "ecs-agent",
    "ecs-telemetry",
    "monitoring"
  ]
}

resource "aws_vpc_endpoint" "interfaces" {
  for_each            = toset(local.endpoints)
  vpc_id              = aws_vpc.monitoring_vpc.id
  service_name        = "com.amazonaws.${data.aws_region.oregon.name}.${each.key}"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true

  subnet_ids         = [aws_subnet.private_1a.id, aws_subnet.private_1b.id]
  security_group_ids = [aws_security_group.vpce.id]
}

resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.monitoring_vpc.id
  service_name      = "com.amazonaws.${data.aws_region.oregon.name}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.private.id]
}
