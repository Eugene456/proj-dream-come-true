#!/bin/bash
# Runs ON THE VM (as root, via SSM Run Command), from /opt/dct.
# Usage: bash deploy.sh <backend_tag> <frontend_tag>
#
# NOTE: no "set -x" here on purpose — it would print secrets into the SSM output.
set -euo pipefail

BACKEND_TAG="${1:?usage: deploy.sh <backend_tag> <frontend_tag>}"
FRONTEND_TAG="${2:?usage: deploy.sh <backend_tag> <frontend_tag>}"
AWS_REGION="${AWS_REGION:-eu-north-1}"
PARAM_PATH="/dct/backend"

cd "$(dirname "$0")"

echo "==> Building backend.env from Parameter Store ($PARAM_PATH)"
umask 077
aws ssm get-parameters-by-path \
  --path "$PARAM_PATH" \
  --with-decryption \
  --region "$AWS_REGION" \
  --query 'Parameters[*].[Name,Value]' \
  --output text \
  | awk -F'\t' '{ name = $1; sub(".*/", "", name); print name "=" $2 }' \
  > backend.env.tmp
mv backend.env.tmp backend.env
echo "    $(wc -l < backend.env) variables written"

echo "==> Image tags: backend=$BACKEND_TAG frontend=$FRONTEND_TAG"
printf 'BACKEND_TAG=%s\nFRONTEND_TAG=%s\n' "$BACKEND_TAG" "$FRONTEND_TAG" > .env

echo "==> Pulling images"
docker compose pull --quiet

echo "==> Starting containers"
docker compose up -d --remove-orphans

echo "==> Applying migrations"
docker compose exec -T backend python manage.py migrate --noinput

echo "==> Health check"
# Django only answers to hosts from DJANGO_ALLOWED_HOSTS, so send that Host header
APP_HOST="$(grep '^DJANGO_ALLOWED_HOSTS=' backend.env | cut -d= -f2 | cut -d, -f1)"

wait_for() {
  local name="$1"; shift
  for _ in $(seq 1 30); do
    if curl -fsS -o /dev/null "$@"; then
      echo "    $name OK"
      return 0
    fi
    sleep 2
  done
  echo "    $name FAILED"
  return 1
}

wait_for "backend"  -H "Host: $APP_HOST" http://127.0.0.1:8000/api/schema/
wait_for "frontend" http://127.0.0.1/

echo "==> Removing unused images"
docker image prune -af --filter "until=24h" > /dev/null

docker compose ps
echo "==> Deploy finished"
