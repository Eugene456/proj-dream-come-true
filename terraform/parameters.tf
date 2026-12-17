# Backend settings for the VM. All live under /dct/backend/ so the VM
# can fetch them in one call and turn them into an .env file on deploy.

resource "random_password" "django_secret_key" {
  length           = 50
  special          = true
  override_special = "!%*-_=+"
}

resource "aws_ssm_parameter" "django_secret_key" {
  name  = "/dct/backend/DJANGO_SECRET_KEY"
  type  = "SecureString"
  value = random_password.django_secret_key.result
}

resource "aws_ssm_parameter" "django_debug" {
  name  = "/dct/backend/DJANGO_DEBUG"
  type  = "String"
  value = "False"
}

# With DEBUG=False Django would require SMTP credentials; print emails to logs instead
resource "aws_ssm_parameter" "email_use_console" {
  name  = "/dct/backend/EMAIL_USE_CONSOLE"
  type  = "String"
  value = "True"
}

resource "aws_ssm_parameter" "django_allowed_hosts" {
  name  = "/dct/backend/DJANGO_ALLOWED_HOSTS"
  type  = "String"
  value = aws_eip.ip.public_ip
}
