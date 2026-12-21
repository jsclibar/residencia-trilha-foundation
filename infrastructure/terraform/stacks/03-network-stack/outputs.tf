output "private_network" {
  description = "IDs privados consumidos pela stack de dados."
  value = {
    vpc_id             = aws_vpc.private.id
    subnets            = [for subnet in aws_subnet.private : subnet.id]
    security_group_ids = { for name, group in aws_security_group.private : name => group.id }
    app_subnets        = [for subnet in aws_subnet.private : subnet.id]
    app_sg             = aws_security_group.private["lambda"].id
  }

  depends_on = [
    aws_route_table_association.private,
    aws_vpc_endpoint.gateway,
    aws_vpc_endpoint.interface,
    aws_vpc_security_group_egress_rule.lambda_to_gateway_endpoints,
    aws_vpc_security_group_egress_rule.lambda_to_proxy,
    aws_vpc_security_group_egress_rule.lambda_to_endpoints,
    aws_vpc_security_group_egress_rule.proxy_to_database,
    aws_vpc_security_group_ingress_rule.lambda_to_proxy,
    aws_vpc_security_group_ingress_rule.lambda_to_endpoints,
    aws_vpc_security_group_ingress_rule.proxy_to_database,
  ]
}
