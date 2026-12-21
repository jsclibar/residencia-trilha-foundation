resource "aws_db_subnet_group" "private" {
  name       = "residencia-f07-marketplace"
  subnet_ids = var.network.subnets
}
