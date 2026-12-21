data "aws_availability_zones" "available" {
  state            = "available"
  exclude_zone_ids = ["use1-az3"]

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

resource "aws_subnet" "private" {
  for_each = {
    a = 0
    b = 1
  }

  vpc_id                  = aws_vpc.private.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 2, each.value)
  availability_zone_id    = sort(data.aws_availability_zones.available.zone_ids)[each.value]
  map_public_ip_on_launch = false
  tags                    = { Name = "residencia-f07-private-${each.key}" }
}
