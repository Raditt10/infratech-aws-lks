output "vpc_id" {
  value = aws_vpc.monitoring_vpc.id
}

output "private_route_table_id" {
  value = aws_route_table.private.id
}
