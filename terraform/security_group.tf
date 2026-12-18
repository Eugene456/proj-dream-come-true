resource "aws_security_group" "allow_web_ports" {
  name        = "allow_web_ports"
  description = "Allow HTTP, HTTPS, SSH inbound traffic and all outbound traffic"

  tags = {
    Name = "allow_web_ports"
  }
}

resource "aws_vpc_security_group_ingress_rule" "front_port_tls" {
  security_group_id = aws_security_group.allow_web_ports.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  ip_protocol       = "tcp"
  to_port           = 443
}

resource "aws_vpc_security_group_ingress_rule" "front_port_simple" {
  security_group_id = aws_security_group.allow_web_ports.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  ip_protocol       = "tcp"
  to_port           = 80
}

resource "aws_vpc_security_group_ingress_rule" "ssh_port" {
  security_group_id = aws_security_group.allow_web_ports.id
  cidr_ipv4         = var.my_ip
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22
}

resource "aws_vpc_security_group_ingress_rule" "stage_http" {
  security_group_id = aws_security_group.allow_web_ports.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 8080
  ip_protocol       = "tcp"
  to_port           = 8080
  description       = "Stage environment (nginx)"
}

resource "aws_vpc_security_group_egress_rule" "allow_all_traffic_ipv4" {
  security_group_id = aws_security_group.allow_web_ports.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1" # semantically equivalent to all ports
}