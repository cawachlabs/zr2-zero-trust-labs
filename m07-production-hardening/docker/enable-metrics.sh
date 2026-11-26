#!/usr/bin/env bash
# Turns on zrok's metrics for an instance that was first started without them (zrok 2.0.11, the official compose
# project with our compose.production.yml). zrok's setup writes its controller settings only once, so turning metrics
# on later means three edits, which this script makes:
#   1. the OpenZiti controller writes a usage event for every circuit, every 5 seconds, to a file
#      (/ziti-controller/fabric-usage.json, which the metrics bridge reads as /ziti-data/fabric-usage.json)
#   2. the OpenZiti router reports every 5 seconds instead of every minute
#   3. the zrok controller reads those events (bridge + RabbitMQ) and stores them in InfluxDB
# and three lines in .env: metrics on, the InfluxDB version pinned, and the "metrics" profile on for every docker
# compose command (so the bridge and InfluxDB start with the rest, after a reboot too).
# Every changed file is copied first into ~/zrok2-backup-<time>/. Nothing secret is printed.
#
# Usage, in the folder with compose.yml and .env:   bash enable-metrics.sh
# Measured on the course's server, 2026-11-26 (field notes M07, round 1).
set -euo pipefail

INFLUXDB_IMAGE=influxdb:2.8.0-alpine
ZRK=/var/lib/zrok2/config/ctrl.yaml

[ -f compose.yml ] && [ -f .env ] || { echo "Run this in the folder that holds compose.yml and .env."; exit 1; }
grep -q '^ZROK2_INFLUX_TOKEN=.\+' .env || { echo ".env has no ZROK2_INFLUX_TOKEN; nothing changed."; exit 1; }
if docker compose exec -T zrok2-controller grep -q '^metrics:' "$ZRK"; then
  echo "Metrics are already on in the zrok controller's settings; nothing changed."; exit 0
fi

backup=~/zrok2-backup-$(date +%Y%m%d-%H%M%S)
mkdir -m 700 "$backup"
cp -p .env "$backup/env"
docker compose cp zrok2-controller:"$ZRK" "$backup/ctrl.yaml" >/dev/null 2>&1
docker compose cp ziti-controller:/ziti-controller/config.yml "$backup/ziti-controller-config.yml" >/dev/null 2>&1
docker compose cp ziti-router:/ziti-router/config.yml "$backup/ziti-router-config.yml" >/dev/null 2>&1
chmod 600 "$backup"/*
echo "1/6  Backed up .env and the three settings files to $backup"

docker compose exec -T ziti-controller sh -c 'grep -q "^events:" config.yml || cat >> config.yml' <<'EOF'

# zrok metrics: one usage event per circuit, every 5 seconds, into a file the metrics bridge reads
events:
  jsonLogger:
    subscriptions:
      - type: fabric.usage
        version: 3
    handler:
      type: file
      format: json
      path: /ziti-controller/fabric-usage.json

network:
  intervalAgeThreshold: 5s
  metricsReportInterval: 5s
EOF
echo "2/6  OpenZiti controller: writes usage events to fabric-usage.json"

docker compose exec -T ziti-router sh -c \
  'grep -q "^  reportInterval: 5s" config.yml || sed -i "s/^  reportInterval: 1m$/  reportInterval: 5s\n  intervalAgeThreshold: 5s/" config.yml'
echo "3/6  OpenZiti router: reports every 5 seconds"

token=$(grep '^ZROK2_INFLUX_TOKEN=' .env | cut -d= -f2-)
docker compose exec -T zrok2-controller sh -c "cat >> $ZRK" <<EOF

bridge:
  source:
    type: fileSource
    path: /ziti-data/fabric-usage.json
  sink:
    type: amqpSink
    url: amqp://guest:guest@rabbitmq:5672
    queue_name: events

metrics:
  agent:
    source:
      type: amqpSource
      url: amqp://guest:guest@rabbitmq:5672
      queue_name: events
  influx:
    url: "http://influxdb:8086"
    bucket: zrok2
    org: zrok2
    token: "${token}"
EOF
unset token
echo "4/6  zrok controller: reads the events and stores them in InfluxDB"

grep -q '^COMPOSE_PROFILES=' .env || printf '\n# Metrics (M07)\nZROK2_METRICS_ENABLED=true\nINFLUXDB_IMAGE=%s\nCOMPOSE_PROFILES=metrics\n' "$INFLUXDB_IMAGE" >> .env
echo "5/6  .env: metrics on, $INFLUXDB_IMAGE, the metrics profile on"

docker compose restart ziti-controller ziti-router >/dev/null 2>&1
for _ in $(seq 1 60); do docker compose exec -T ziti-controller test -s /ziti-controller/fabric-usage.json 2>/dev/null && break; sleep 3; done
docker compose up -d >/dev/null 2>&1
docker compose restart zrok2-controller >/dev/null 2>&1
for _ in $(seq 1 60); do docker compose ps zrok2-controller --format '{{.Status}}' | grep -q healthy && break; sleep 2; done
echo "6/6  Restarted; the metrics bridge and InfluxDB are running:"
docker compose ps zrok2-metrics-bridge influxdb --format '     {{.Service}}  {{.Status}}'
