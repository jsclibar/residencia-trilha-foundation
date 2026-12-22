resource "aws_route53_record" "frontend" {
  for_each = toset([
    var.domain_name,
    "www.${var.domain_name}"
  ])

  zone_id = data.aws_route53_zone.public.zone_id
  name    = each.value
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.frontend.domain_name
    zone_id                = aws_cloudfront_distribution.frontend.hosted_zone_id
    evaluate_target_health = false
  }
}
