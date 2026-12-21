#!/bin/bash
# Idempotent certbot setup: install (snap) + Route 53 plugin, get missing certs, install renewal hook.
# Called by deploy.sh BEFORE nginx starts: prod nginx won't start without both certificates.
set -euo pipefail
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/snap/bin

AWS_REGION="${AWS_REGION:-eu-north-1}"
DOMAIN="dream-come-true.site"

if ! snap list certbot > /dev/null 2>&1; then
  echo "    installing certbot"
  snap install --classic certbot
  snap set certbot trust-plugin-with-root=ok
fi

if ! snap list certbot-dns-route53 > /dev/null 2>&1; then
  echo "    installing certbot-dns-route53"
  snap install certbot-dns-route53
  snap connect certbot:plugin certbot-dns-route53
fi

EMAIL="$(aws ssm get-parameter --name /dct/infra/ACME_EMAIL \
  --region "$AWS_REGION" --query Parameter.Value --output text)"

get_cert() {
  local name="$1"; shift
  certbot certonly --dns-route53 --non-interactive --agree-tos --no-eff-email \
    -m "$EMAIL" --keep-until-expiring --cert-name "$name" "$@"
}

get_cert "$DOMAIN" -d "$DOMAIN" -d "www.$DOMAIN"
get_cert "stage.$DOMAIN" -d "stage.$DOMAIN"

install -D -m 755 certbot-reload-nginx.sh /etc/letsencrypt/renewal-hooks/deploy/reload-nginx.sh