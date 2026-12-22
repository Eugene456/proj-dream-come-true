#!/bin/bash
# Runs ON THE VM (as root, via SSM Run Command), from /opt/dct.
# Usage: bash deploy.sh [<backend_tag> <frontend_tag>]
#        no tags = infra-only deploy: keep the image tags already in .env
#
# NOTE: no "set -x" here on purpose — it would print secrets into the SSM output.
set -euo pipefail

BACKEND_TAG="${1:-}"
FRONTEND_TAG="${2:-}"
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

if [ -n "$BACKEND_TAG" ] && [ -n "$FRONTEND_TAG" ]; then
  echo "==> New image tags: backend=$BACKEND_TAG frontend=$FRONTEND_TAG"
  printf 'BACKEND_TAG=%s\nFRONTEND_TAG=%s\n' "$BACKEND_TAG" "$FRONTEND_TAG" > .env
elif [ -z "$BACKEND_TAG" ] && [ -z "$FRONTEND_TAG" ]; then
  [ -f .env ] || { echo "Infra-only deploy, but /opt/dct/.env is missing: nothing to keep"; exit 1; }
  echo "==> Infra-only deploy, keeping current tags:"
  cat .env
else
  echo "usage: deploy.sh [<backend_tag> <frontend_tag>]  (both or none)"; exit 1
fi

echo "==> Ensuring certbot and certificates"
bash setup-certbot.sh

echo "==> Ensuring shared network dct-edge"
docker network inspect dct-edge > /dev/null 2>&1 || docker network create dct-edge

echo "==> Pulling images"
docker compose pull --quiet

echo "==> Starting containers"
docker compose up -d --remove-orphans

docker compose exec -T nginx nginx -s reload

echo "==> Checking for pending migrations"
if ! docker compose exec -T backend python manage.py migrate --check > /dev/null 2>&1; then
  echo "    Pending migrations found, backing up database first"
  bash backup.sh pre-migrate
else
  echo "    No pending migrations"
fi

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

wait_for "backend"  --resolve "$APP_HOST:443:127.0.0.1" "https://$APP_HOST/api/schema/"
wait_for "frontend" --resolve "$APP_HOST:443:127.0.0.1" "https://$APP_HOST/"

echo "==> Removing unused images"
docker image prune -af --filter "until=1h" > /dev/null

echo "==> Installing backup schedule"
cat > /etc/cron.d/dct-backup <<'EOF'
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/snap/bin
0 3 * * * root bash /opt/dct/backup.sh daily 2>&1 | logger -t dct-backup
EOF
chmod 644 /etc/cron.d/dct-backup

echo "==> Ensuring CloudWatch agent"
bash setup-cwagent.sh

docker compose ps
echo "==> Deploy finished"
