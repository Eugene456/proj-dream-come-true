resource "aws_route53_zone" "main" {
  name = "dream-come-true.site"
}

resource "aws_route53_record" "apex" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "dream-come-true.site"
  type    = "A"
  ttl     = 300
  records = [aws_eip.ip.public_ip]
}

resource "aws_route53_record" "www" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "www.dream-come-true.site"
  type    = "A"
  ttl     = 300
  records = [aws_eip.ip.public_ip]
}

resource "aws_route53_record" "stage" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "stage.${aws_route53_zone.main.name}"
  type    = "A"
  ttl     = 300
  records = [aws_eip.ip.public_ip]
}