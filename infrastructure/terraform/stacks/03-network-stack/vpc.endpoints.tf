locals {
  endpoint_access = {
    s3 = {
      actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
      resources = ["arn:aws:s3:::residencia-f06-product-images-637423180547/*"]
    }
    dynamodb = {
      actions   = ["dynamodb:GetItem", "dynamodb:PutItem", "dynamodb:UpdateItem", "dynamodb:DeleteItem", "dynamodb:Scan"]
      resources = ["arn:aws:dynamodb:us-east-1:637423180547:table/residencia-f06-marketplace"]
    }
    sqs = {
      actions   = ["sqs:SendMessage"]
      resources = ["arn:aws:sqs:us-east-1:637423180547:residencia-f06-order-events"]
    }
    secretsmanager = {
      actions   = ["secretsmanager:GetSecretValue"]
      resources = ["arn:aws:secretsmanager:us-east-1:637423180547:secret:rds!db-*"]
    }
  }

  endpoint_policies = {
    for service, access in local.endpoint_access : service => jsonencode({
      Version = "2012-10-17"
      Statement = [merge({
        Effect    = "Allow"
        Principal = "*"
        Action    = access.actions
        Resource  = access.resources
        }, service == "secretsmanager" ? {
        Condition = {
          StringEquals = {
            "secretsmanager:ResourceTag/aws:rds:primaryDBInstanceArn" = "arn:aws:rds:us-east-1:637423180547:db:residencia-f07-marketplace"
          }
        }
      } : {})]
    })
  }
}

resource "aws_vpc_endpoint" "gateway" {
  for_each = toset(["s3", "dynamodb"])

  vpc_id            = aws_vpc.private.id
  service_name      = "com.amazonaws.us-east-1.${each.key}"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.private.id]
  policy            = local.endpoint_policies[each.key]
}

resource "aws_vpc_endpoint" "interface" {
  for_each = toset(["sqs", "secretsmanager"])

  vpc_id              = aws_vpc.private.id
  service_name        = "com.amazonaws.us-east-1.${each.key}"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  subnet_ids          = [for subnet in aws_subnet.private : subnet.id]
  security_group_ids  = [aws_security_group.private["endpoints"].id]
  policy              = local.endpoint_policies[each.key]
}
