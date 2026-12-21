# Backend settings for the VM. All live under /dct/backend/ so the VM
# can fetch them in one call and turn them into an .env file on deploy.

locals {
  prod_host = aws_route53_zone.main.name
  prod_url  = "https://${local.prod_host}"
}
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
  value = local.prod_host
}

resource "aws_ssm_parameter" "email_verification_url" {
  name  = "/dct/backend/EMAIL_VERIFICATION_URL"
  type  = "String"
  value = "${local.prod_url}/verify-email/"
}

resource "aws_ssm_parameter" "password_reset_url" {
  name  = "/dct/backend/PASSWORD_RESET_URL"
  type  = "String"
  value = "${local.prod_url}/reset-password"
}

resource "aws_ssm_parameter" "csrf_trusted_origins" {
  name  = "/dct/backend/CSRF_TRUSTED_ORIGINS"
  type  = "String"
  value = local.prod_url
}

# PostgreSQL runs as a container on the VM (see deploy/compose.yaml)
resource "random_password" "postgres_password" {
  length  = 32
  special = false
}

resource "aws_ssm_parameter" "postgres_password" {
  name  = "/dct/backend/POSTGRES_PASSWORD"
  type  = "SecureString"
  value = random_password.postgres_password.result
}

resource "aws_ssm_parameter" "postgres_db" {
  name  = "/dct/backend/POSTGRES_DB"
  type  = "String"
  value = "dream_come_true"
}

resource "aws_ssm_parameter" "postgres_user" {
  name  = "/dct/backend/POSTGRES_USER"
  type  = "String"
  value = "dream_user"
}

resource "aws_ssm_parameter" "postgres_host" {
  name  = "/dct/backend/POSTGRES_HOST"
  type  = "String"
  value = "db"
}