#!/usr/bin/env bash
# Installs the network helper and the two systemd units, then starts the UPF.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"
load_env
need_sudo

sudo install -d /etc/edge-upf
sudo install -m 0644 "$ENV_FILE" /etc/edge-upf/edge-upf.env
sudo install -m 0755 "$REPO_ROOT/scripts/edge-upf-net.sh" /usr/local/sbin/edge-upf-net
sudo install -m 0644 "$REPO_ROOT/systemd/edge-upf-net.service" /etc/systemd/system/
sudo install -m 0644 "$REPO_ROOT/systemd/open5gs-upfd.service" /etc/systemd/system/

# Remove the runtime NAT rule from the old manual setup if it is still there.
sudo iptables -t nat -D POSTROUTING -s "$UE_SUBNET" -o wlan0 -j MASQUERADE 2>/dev/null || true

sudo systemctl daemon-reload
sudo systemctl enable --now edge-upf-net.service
sudo systemctl enable open5gs-upfd.service
sudo systemctl restart open5gs-upfd.service
sleep 2
systemctl --no-pager --lines=5 status open5gs-upfd.service || true
ok "UPF service installed. Run scripts/verify-upf.sh next."
