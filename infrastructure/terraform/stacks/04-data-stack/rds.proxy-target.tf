resource "aws_db_proxy_default_target_group" "marketplace" {
  db_proxy_name = aws_db_proxy.marketplace.name
  connection_pool_config {
    max_connections_percent   = 70
    connection_borrow_timeout = 30
  }
}

resource "aws_db_proxy_target" "marketplace" {
  db_proxy_name          = aws_db_proxy.marketplace.name
  target_group_name      = aws_db_proxy_default_target_group.marketplace.name
  db_instance_identifier = aws_db_instance.marketplace.identifier
}
