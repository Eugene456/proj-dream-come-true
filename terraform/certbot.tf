# Email for the Let's Encrypt account (expiry notices). Read by deploy/setup-certbot.sh on the VM.
resource "aws_ssm_parameter" "acme_email" {
  name  = "/dct/infra/ACME_EMAIL"
  type  = "String"
  value = var.budget_alert_email
}