locals {
  prod_host = aws_route53_zone.main.name
  prod_url  = "https://${local.prod_host}"

  common_backend_params = {
    SMTP_HOST          = "smtp.gmail.com"
    SMTP_PORT          = "587"
    SMTP_USERNAME      = "dreamcometrue270@gmail.com"
    DEFAULT_FROM_EMAIL = "Dream Come True <dreamcometrue270@gmail.com>"
    GOOGLE_CLIENT_ID   = "1082196326567-ve5u919qut39mg3anuvp5tgjtkd4hfep.apps.googleusercontent.com"
  }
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

resource "aws_ssm_parameter" "email_use_console" {
  name  = "/dct/backend/EMAIL_USE_CONSOLE"
  type  = "String"
  value = "False"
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

resource "aws_ssm_parameter" "smtp_password" {
  name  = "/dct/backend/SMTP_PASSWORD"
  type  = "SecureString"
  value = "set-me-via-cli"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "common_backend" {
  for_each = local.common_backend_params

  name  = "/dct/backend/${each.key}"
  type  = "String"
  value = each.value
}

resource "aws_ssm_parameter" "nova_post_api_key" {
  name  = "/dct/backend/NOVA_POST_API_KEY"
  type  = "SecureString"
  value = "set-me-via-cli"

  lifecycle {
    ignore_changes = [value]
  }
}
