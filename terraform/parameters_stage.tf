# Backend settings for the STAGE environment (same VM, port 8080).

locals {
  stage_url = "http://${aws_eip.ip.public_ip}:8080"

  stage_backend_params = {
    DJANGO_DEBUG           = "False"
    EMAIL_USE_CONSOLE      = "True"
    DJANGO_ALLOWED_HOSTS   = aws_eip.ip.public_ip
    EMAIL_VERIFICATION_URL = "${local.stage_url}/verify-email/"
    PASSWORD_RESET_URL     = "${local.stage_url}/reset-password"
    POSTGRES_DB            = "dream_come_true_stage"
    POSTGRES_USER          = "dream_user_stage"
    POSTGRES_HOST          = "db"
  }
}

resource "aws_ssm_parameter" "stage_backend" {
  for_each = local.stage_backend_params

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