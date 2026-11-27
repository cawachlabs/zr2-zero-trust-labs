#!/usr/bin/env bash
# Backs up a zrok instance (the official compose project with our compose.production.yml) into one file.
#
# zrok's state lives in Docker volumes: the zrok store (PostgreSQL), zrok's settings and its frontend identity, the
# OpenZiti controller (its settings, certificates and database), the router, RabbitMQ, InfluxDB and Caddy's
# certificates. A database file copied while its program runs may not be consistent, so this is a cold backup:
#   1. stop every container          2. archive every volume, plus .env and the Caddyfile
#   3. start everything again        4. pack it all into ~/backups/zrok2-<date>-<time>.tar.gz (readable by you only)
# The file holds every secret of the instance (.env, the database, the certificates): keep it like a password.
# Shares are down while the containers are stopped.
#
# Usage, in the folder with compose.yml and .env:   bash backup.sh
set -euo pipefail

[ -f compose.yml ] && [ -f .env ] || { echo "Run this in the folder that holds compose.yml and .env."; exit 1; }
project=$(docker compose config | sed -n 's/^name: //p' | head -n 1)
image=postgres:$(grep '^POSTGRES_TAG=' .env | cut -d= -f2-)   # already on the server; it has tar
stamp=zrok2-$(date +%Y%m%d-%H%M%S)
work=~/backups/$stamp
mkdir -p -m 700 ~/backups
mkdir -m 700 "$work"

start=$(date +%s)
docker compose stop >/dev/null 2>&1
echo "1/4  Stopped every container"

for volume in $(docker compose config --volumes); do
  docker run --rm -v "${project}_${volume}:/data:ro" -v "$work:/backup" "$image" \
    tar czf "/backup/${volume}.tar.gz" -C /data .
done
cp -p .env "$work/env"
cp -p Caddyfile "$work/Caddyfile"
echo "2/4  Archived $(docker compose config --volumes | wc -l) volumes, .env and the Caddyfile"

docker compose up -d >/dev/null 2>&1
echo "3/4  Started again ($(( $(date +%s) - start )) s with the containers stopped)"

tar czf ~/backups/$stamp.tar.gz -C ~/backups "$stamp"
rm -rf "$work"
chmod 600 ~/backups/$stamp.tar.gz
echo "4/4  Backup: ~/backups/$stamp.tar.gz ($(du -h ~/backups/$stamp.tar.gz | cut -f1))"
