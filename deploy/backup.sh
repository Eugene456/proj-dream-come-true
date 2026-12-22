#!/bin/bash
# Runs ON THE VM (as root, by cron or deploy.sh), from /opt/dct.
# Dumps the Postgres database and uploads it to S3.
set -euo pipefail

cd "$(dirname "$0")"

AWS_REGION="${AWS_REGION:-eu-north-1}"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
BUCKET="dct-db-backups-${ACCOUNT_ID}"
KIND="${1:-daily}"
KEY="postgres/${KIND}/$(date -u +%Y-%m-%d_%H%M%S).dump"

TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT

echo "==> Dumping database"
docker compose exec -T db sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Fc' > "$TMP"

echo "==> Uploading to s3://${BUCKET}/${KEY}"
aws s3 cp "$TMP" "s3://${BUCKET}/${KEY}" --region "$AWS_REGION" --only-show-errors

echo "==> Reporting success to CloudWatch"
aws cloudwatch put-metric-data --region "$AWS_REGION" \
  --namespace DCT/Backup --metric-name BackupSucceeded --value 1 --unit Count

echo "==> Backup done ($(du -h "$TMP" | cut -f1))"