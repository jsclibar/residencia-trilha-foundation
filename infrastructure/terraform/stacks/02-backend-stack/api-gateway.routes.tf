resource "aws_api_gateway_resource" "products" {
  rest_api_id = aws_api_gateway_rest_api.marketplace.id
  parent_id   = aws_api_gateway_rest_api.marketplace.root_resource_id
  path_part   = "products"
}

resource "aws_api_gateway_resource" "product" {
  rest_api_id = aws_api_gateway_rest_api.marketplace.id
  parent_id   = aws_api_gateway_resource.products.id
  path_part   = "{id}"
}

resource "aws_api_gateway_resource" "orders" {
  rest_api_id = aws_api_gateway_rest_api.marketplace.id
  parent_id   = aws_api_gateway_rest_api.marketplace.root_resource_id
  path_part   = "orders"
}

resource "aws_api_gateway_resource" "seller" {
  rest_api_id = aws_api_gateway_rest_api.marketplace.id
  parent_id   = aws_api_gateway_rest_api.marketplace.root_resource_id
  path_part   = "seller"
}

resource "aws_api_gateway_resource" "seller_orders" {
  rest_api_id = aws_api_gateway_rest_api.marketplace.id
  parent_id   = aws_api_gateway_resource.seller.id
  path_part   = "orders"
}

locals {
  # As chaves identificam as operações usadas na declaração dos métodos e das integrações.
  api_routes = {
    list_products = {
      resource_id = aws_api_gateway_resource.products.id
      path        = aws_api_gateway_resource.products.path
      http_method = "GET"
      lambda      = "catalog_api"
    }
    create_product = {
      resource_id = aws_api_gateway_resource.products.id
      path        = aws_api_gateway_resource.products.path
      http_method = "POST"
      lambda      = "catalog_api"
    }
    update_product = {
      resource_id = aws_api_gateway_resource.product.id
      path        = aws_api_gateway_resource.product.path
      http_method = "PUT"
      lambda      = "catalog_api"
    }
    delete_product = {
      resource_id = aws_api_gateway_resource.product.id
      path        = aws_api_gateway_resource.product.path
      http_method = "DELETE"
      lambda      = "catalog_api"
    }
    create_order = {
      resource_id = aws_api_gateway_resource.orders.id
      path        = aws_api_gateway_resource.orders.path
      http_method = "POST"
      lambda      = "order_api"
    }
    list_buyer_orders = {
      resource_id = aws_api_gateway_resource.orders.id
      path        = aws_api_gateway_resource.orders.path
      http_method = "GET"
      lambda      = "order_api"
    }
    list_seller_orders = {
      resource_id = aws_api_gateway_resource.seller_orders.id
      path        = aws_api_gateway_resource.seller_orders.path
      http_method = "GET"
      lambda      = "order_api"
    }
  }

  api_lambda_functions = {
    catalog_api = aws_lambda_function.catalog_api
    order_api   = aws_lambda_function.order_api
  }
}

resource "aws_api_gateway_method" "operation" {
  for_each = local.api_routes

  rest_api_id = aws_api_gateway_rest_api.marketplace.id
  resource_id = each.value.resource_id
  http_method = each.value.http_method

  # Sem escopos OAuth, o authorizer usa o ID token enviado pela SPA.
  authorization = "COGNITO_USER_POOLS"
  authorizer_id = aws_api_gateway_authorizer.marketplace.id
}

resource "aws_api_gateway_integration" "operation" {
  for_each = local.api_routes

  rest_api_id             = aws_api_gateway_rest_api.marketplace.id
  resource_id             = aws_api_gateway_method.operation[each.key].resource_id
  http_method             = aws_api_gateway_method.operation[each.key].http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = local.api_lambda_functions[each.value.lambda].invoke_arn
}
