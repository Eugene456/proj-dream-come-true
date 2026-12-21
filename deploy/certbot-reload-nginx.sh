#!/bin/bash
# certbot deploy hook: runs only after a certificate was actually renewed.
# Both certs (prod + stage) are served by the PROD nginx, so one reload covers both.
set -euo pipefail
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

cd /opt/dct
docker compose exec -T nginx nginx -s reload
logger -t certbot-hook "nginx reloaded after renewal of ${RENEWED_LINEAGE:-unknown}"