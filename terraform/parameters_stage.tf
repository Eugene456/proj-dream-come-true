locals {
  stage_host = aws_route53_record.stage.fqdn
  stage_url  = "https://${local.stage_host}"

  stage_backend_params = {
    DJANGO_DEBUG           = "False"
    EMAIL_USE_CONSOLE      = "False"
    DJANGO_ALLOWED_HOSTS   = local.stage_host
    EMAIL_VERIFICATION_URL = "${local.stage_url}/verify-email/"
    PASSWORD_RESET_URL     = "${local.stage_url}/reset-password"
    POSTGRES_DB            = "dream_come_true_stage"
    POSTGRES_USER          = "dream_user_stage"
    POSTGRES_HOST          = "db"
    CSRF_TRUSTED_ORIGINS   = local.stage_url
  }
}

resource "aws_ssm_parameter" "stage_backend" {
  for_each = merge(local.common_backend_params, local.stage_backend_params)

  name  = "/dct/stage/backend/${each.key}"
  type  = "String"
  value = each.value
}

resource "random_password" "stage_django_secret_key" {
  length           = 50
  special          = true
  override_special = "!%*-_=+"
}

resource "aws_ssm_parameter" "stage_django_secret_key" {
  name  = "/dct/stage/backend/DJANGO_SECRET_KEY"
  type  = "SecureString"
  value = random_password.stage_django_secret_key.result
}

resource "random_password" "stage_postgres_password" {
  length  = 32
  special = false
}

resource "aws_ssm_parameter" "stage_postgres_password" {
  name  = "/dct/stage/backend/POSTGRES_PASSWORD"
  type  = "SecureString"
  value = random_password.stage_postgres_password.result
}

resource "aws_ssm_parameter" "stage_smtp_password" {
  name  = "/dct/stage/backend/SMTP_PASSWORD"
  type  = "SecureString"
  value = "set-me-via-cli"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "stage_nova_post_api_key" {
  name  = "/dct/stage/backend/NOVA_POST_API_KEY"
  type  = "SecureString"
  value = "set-me-via-cli"

  lifecycle {
    ignore_changes = [value]
  }
}
