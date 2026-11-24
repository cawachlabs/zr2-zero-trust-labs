#!/usr/bin/env bash
# Writes .env for your zrok instance, next to zrok's compose files:
#   - your zone (the DNS name under which every share gets its address)
#   - every version the instance runs (change them here, nowhere else)
#   - five secrets made on this server with openssl - never shown, never typed
#   - your Cloudflare token, typed at a hidden prompt (nothing on screen, nothing in the shell's history)
# The secrets are set once: zrok copies them into its own settings at the first start, so this script refuses to
# overwrite an existing .env.
#
# Usage, in the folder with compose.yml:   bash make-env.sh zrok.example.com
set -euo pipefail

zone="${1:?Usage: bash make-env.sh <zone>, for example: bash make-env.sh zrok.example.com}"
[ -f compose.yml ] || { echo "Run this in the folder that holds compose.yml."; exit 1; }
[ -e .env ] && { echo ".env already exists. Its secrets are set once; this script will not overwrite it."; exit 1; }

read -rsp "Cloudflare token: " cf_token; echo
[ -n "$cf_token" ] || { echo "No token typed; nothing written."; exit 1; }

umask 077
secret() { openssl rand -hex 32; }

cat > .env <<EOF
# zrok instance settings - readable by this user only (mode 600). Never copy this file into git.

ZROK2_DNS_ZONE=${zone}

# Versions
ZROK2_TAG=2.0.11
ZITI_CONTROLLER_TAG=2.0.8
ZITI_ROUTER_TAG=2.0.8
CADDY_VERSION=2.11.9
CADDY_DNS_PLUGIN_VERSION=v0.2.4
POSTGRES_TAG=16.16-alpine
RABBITMQ_TAG=3.13.7-management-alpine

# Secrets, made on this server
ZROK2_ADMIN_TOKEN=$(secret)
ZITI_PWD=$(secret)
ZROK2_DB_PASSWORD=$(secret)
ZROK2_INFLUX_PASSWORD=$(secret)
ZROK2_INFLUX_TOKEN=$(secret)

# HTTPS certificates through Cloudflare DNS
CADDY_DNS_PLUGIN=cloudflare
CADDY_DNS_PLUGIN_TOKEN=${cf_token}

# The three compose files, in order
COMPOSE_FILE=compose.yml:compose.caddy.yml:compose.production.yml
EOF
unset cf_token
chmod 600 .env

echo "Wrote .env (secrets hidden below):"
sed -E 's/^(ZROK2_ADMIN_TOKEN|ZITI_PWD|ZROK2_DB_PASSWORD|ZROK2_INFLUX_PASSWORD|ZROK2_INFLUX_TOKEN|CADDY_DNS_PLUGIN_TOKEN)=.*/\1=<hidden>/' .env
