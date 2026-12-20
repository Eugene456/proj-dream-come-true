#!/bin/bash

set -euo pipefail

COMPONENT="${1:?usage: deploy-stage.sh <backend|frontend> <tag>}"
TAG="${2:?usage: deploy-stage.sh <backend|frontend> <tag>}"
AWS_REGION="${AWS_REGION:-eu-north-1}"
PARAM_PATH="/dct/stage/backend"
RAW="https://raw.githubusercontent.com/Eugene456/proj-dream-come-true/main/deploy/stage"

# Defense in depth: the SSM document already validates these, check again anyway
case "$COMPONENT" in backend|frontend) ;; *) echo "bad component: $COMPONENT"; exit 1 ;; esac
[[ "$TAG" =~ ^[0-9a-f]{7,40}$ ]] || { echo "bad tag: $TAG"; exit 1; }

cd "$(dirname "$0")"

# Backend and frontend repos may push at the same time: one deploy at a time
exec 9> .deploy.lock
flock 9

echo "==> Fetching nginx.conf"
curl -fsSL "$RAW/nginx.conf" -o nginx.conf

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

echo "==> Updating tags (only $COMPONENT changes)"
STAGE_BACKEND_TAG=""
STAGE_FRONTEND_TAG=""
[ -f .env ] && source .env
if [ "$COMPONENT" = backend ]; then STAGE_BACKEND_TAG="$TAG"; else STAGE_FRONTEND_TAG="$TAG"; fi
printf 'STAGE_BACKEND_TAG=%s\nSTAGE_FRONTEND_TAG=%s\n' \
  "${STAGE_BACKEND_TAG:-none}" "${STAGE_FRONTEND_TAG:-none}" > .env
cat .env


if [ "$COMPONENT" = backend ]; then SERVICES="db backend"; else SERVICES="frontend"; fi
BOTH=false
if [ -n "$STAGE_BACKEND_TAG" ] && [ "$STAGE_BACKEND_TAG" != none ] \
   && [ -n "$STAGE_FRONTEND_TAG" ] && [ "$STAGE_FRONTEND_TAG" != none ]; then
  BOTH=true
  SERVICES="$SERVICES nginx"
fi

echo "==> Ensuring shared network dct-edge"
docker network inspect dct-edge > /dev/null 2>&1 || docker network create dct-edge

echo "==> Pulling: $SERVICES"
docker compose pull --quiet $SERVICES

echo "==> Starting: $SERVICES"
docker compose up -d $SERVICES

if [ "$BOTH" = true ]; then
  docker compose exec -T nginx nginx -s reload
fi

if [ "$COMPONENT" = backend ]; then
  echo "==> Applying migrations"
  docker compose exec -T backend python manage.py migrate --noinput
fi

if [ "$BOTH" = true ]; then
  echo "==> Health check"
  APP_HOST="$(grep '^DJANGO_ALLOWED_HOSTS=' backend.env | cut -d= -f2 | cut -d, -f1)"
  wait_for() {
    local name="$1"; shift
    for _ in $(seq 1 30); do
      if curl -fsS -o /dev/null "$@"; then echo "    $name OK"; return 0; fi
      sleep 2
    done
    echo "    $name FAILED"; return 1
  }
  wait_for "backend"  -H "Host: $APP_HOST:8080" http://127.0.0.1:8080/api/schema/
  wait_for "frontend" http://127.0.0.1:8080/
else
  echo "==> Skipping health check: stage is not complete yet (other part never deployed)"
fi

echo "==> Removing unused images"
docker image prune -af --filter "until=24h" > /dev/null

docker compose ps
echo "==> Stage deploy finished"