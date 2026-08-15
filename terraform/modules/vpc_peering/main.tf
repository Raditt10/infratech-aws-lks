terraform {
  required_providers {
    aws = {
      source                = "hashicorp/aws"
      version               = "~> 5.0"
      configuration_aliases = [aws, aws.oregon]
    }
  }
}

# Requester in us-east-1
resource "aws_vpc_peering_connection" "requester" {
  provider    = aws
  vpc_id      = var.requester_vpc_id
  peer_vpc_id = var.accepter_vpc_id
  peer_region = "us-west-2"
  tags        = { Name = "pcx-lks-2026" }
}

# Accepter in us-west-2
resource "aws_vpc_peering_connection_accepter" "accepter" {
  provider                  = aws.oregon
  vpc_peering_connection_id = aws_vpc_peering_connection.requester.id
  tags                      = { Name = "pcx-lks-2026" }
}

# Route in us-east-1 (lks-private-rt) pointing to us-west-2 CIDR
resource "aws_route" "requester" {
  provider                  = aws
  route_table_id            = var.requester_route_table_id
  destination_cidr_block    = var.accepter_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.requester.id
}

# Route in us-west-2 (lks-monitoring-rt) pointing to us-east-1 CIDR
resource "aws_route" "accepter" {
  provider                  = aws.oregon
  route_table_id            = var.accepter_route_table_id
  destination_cidr_block    = var.requester_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.requester.id
}
