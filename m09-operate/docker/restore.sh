#!/usr/bin/env bash
# Restores a zrok instance from a file made by backup.sh. Everything the instance holds now is replaced by the backup.
#   1. stop and remove the containers and every volume   2. create empty volumes (and the containers, not started)
#   3. unpack each volume from the backup                 4. start everything
# The folder's .env and Caddyfile are put back only if they are missing (a new server); otherwise they stay.
#
# Usage, in the folder with compose.yml:   bash restore.sh ~/backups/zrok2-<date>-<time>.tar.gz
set -euo pipefail

archive=${1:-}
[ -n "$archive" ] && [ -f "$archive" ] || { echo "Usage: bash restore.sh <backup file>"; exit 1; }
[ -f compose.yml ] || { echo "Run this in the folder that holds compose.yml."; exit 1; }

unpacked=$(mktemp -d)
trap 'rm -rf "$unpacked"' EXIT
tar xzf "$archive" -C "$unpacked"
from=$(echo "$unpacked"/zrok2-*)
[ -f .env ] || cp -p "$from/env" .env
[ -f Caddyfile ] || cp -p "$from/Caddyfile" Caddyfile
project=$(docker compose config | sed -n 's/^name: //p' | head -n 1)
image=postgres:$(grep '^POSTGRES_TAG=' .env | cut -d= -f2-)

start=$(date +%s)
docker compose down --volumes >/dev/null 2>&1
echo "1/4  Removed the containers and every volume"

docker compose create >/dev/null 2>&1
echo "2/4  Created empty volumes"

for volume in $(docker compose config --volumes); do
  docker run --rm -v "${project}_${volume}:/data" -v "$from:/backup:ro" "$image" \
    tar xzf "/backup/${volume}.tar.gz" -C /data
done
echo "3/4  Restored $(docker compose config --volumes | wc -l) volumes from $(basename "$archive")"

docker compose up -d >/dev/null 2>&1
echo "4/4  Started ($(( $(date +%s) - start )) s in all)"
