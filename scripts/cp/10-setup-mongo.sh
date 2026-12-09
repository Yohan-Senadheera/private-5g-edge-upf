#!/usr/bin/env bash
# Runs MongoDB (the subscriber database for UDR/PCF) in Docker on the
# control plane node. MongoDB 5+ needs ARMv8.2 (Pi 5); a Pi 4 gets 4.4.
set -euo pipefail
. "$(dirname "$0")/../lib/common.sh"
need_sudo

if ! command -v docker >/dev/null; then
    sudo apt-get install -y docker.io
    sudo systemctl enable --now docker
fi

if [ "$(uname -m)" != aarch64 ] || grep -qw atomics /proc/cpuinfo; then
    image=mongo:7.0
else
    image=mongo:4.4
fi

if sudo docker ps -a --format '{{.Names}}' | grep -qx open5gs-mongo; then
    sudo docker start open5gs-mongo >/dev/null
else
    sudo docker run -d --name open5gs-mongo --restart unless-stopped \
        -p 127.0.0.1:27017:27017 -v open5gs-mongo:/data/db "$image" >/dev/null
fi

for _ in $(seq 1 30); do
    if sudo docker exec open5gs-mongo sh -c 'command -v mongosh >/dev/null && mongosh --quiet --eval "db.runCommand({ping:1}).ok" || mongo --quiet --eval "db.runCommand({ping:1}).ok"' 2>/dev/null | grep -q 1; then
        ok "MongoDB ($image) is up on 127.0.0.1:27017"; exit 0
    fi
    sleep 2
done
die "MongoDB did not start. Check: sudo docker logs open5gs-mongo"
