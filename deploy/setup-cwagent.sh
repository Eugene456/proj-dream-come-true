#!/bin/bash
# Idempotent CloudWatch Agent setup: install .deb once, (re)apply cwagent.json on every deploy.
set -euo pipefail
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

CTL=/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl
CONFIG=/opt/aws/amazon-cloudwatch-agent/etc/dct.json

if [ ! -x "$CTL" ]; then
  echo "    installing CloudWatch agent"
  tmp="$(mktemp -d)"
  curl -fsSL https://amazoncloudwatch-agent.s3.amazonaws.com/ubuntu/amd64/latest/amazon-cloudwatch-agent.deb \
    -o "$tmp/cwagent.deb"
  dpkg -i -E "$tmp/cwagent.deb"
  rm -rf "$tmp"
fi

install -D -m 644 cwagent.json "$CONFIG"
"$CTL" -a fetch-config -m ec2 -s -c "file:$CONFIG"