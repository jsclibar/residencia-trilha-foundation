resource "aws_security_group" "private" {
  for_each = {
    lambda    = "Clientes Lambda privados"
    proxy     = "Proxy PostgreSQL"
    database  = "PostgreSQL privado"
    endpoints = "Endpoints de interface privados"
  }

  name        = "residencia-f07-${each.key}"
  description = each.value
  vpc_id      = aws_vpc.private.id
}
