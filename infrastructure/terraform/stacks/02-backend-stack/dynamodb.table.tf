resource "aws_dynamodb_table" "marketplace" {
  name         = "${local.resource_name_prefix}-marketplace"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "pk"

  # Catálogo e pedidos compartilham a chave de partição usada pelos handlers.
  attribute {
    name = "pk"
    type = "S"
  }

  point_in_time_recovery {
    enabled = true
  }
}
