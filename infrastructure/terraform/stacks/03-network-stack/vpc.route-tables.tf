resource "aws_route_table" "private" {
  vpc_id = aws_vpc.private.id
  tags   = { Name = "residencia-f07-private" }
}

resource "aws_route_table_association" "private" {
  for_each       = aws_subnet.private
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private.id
}
