#!/usr/bin/env bash
# Creates one systemd unit per 5G control plane function and starts them.
set -euo pipefail
. "$(dirname "$0")/../lib/common.sh"
need_sudo

NFS="nrf scp amf smf ausf udm udr pcf nssf bsf"

for nf in $NFS; do
    sudo tee "/etc/systemd/system/open5gs-${nf}d.service" >/dev/null <<EOF
[Unit]
Description=Open5GS ${nf^^}
After=network-online.target docker.service
Wants=network-online.target

[Service]
ExecStart=${O5GS_BIN}/open5gs-${nf}d -c ${O5GS_ETC}/${nf}.yaml
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF
done

# This node must not run a UPF of its own.
sudo systemctl disable --now open5gs-upfd.service 2>/dev/null || true

sudo systemctl daemon-reload
for nf in $NFS; do
    sudo systemctl enable "open5gs-${nf}d.service" >/dev/null
    sudo systemctl restart "open5gs-${nf}d.service"
    # NRF and SCP first, so the others can register.
    [ "$nf" = nrf ] || [ "$nf" = scp ] && sleep 2
done
sleep 3

bad=0
for nf in $NFS; do
    if systemctl is-active --quiet "open5gs-${nf}d"; then ok "${nf^^} running"; else fail "${nf^^} not running: journalctl -u open5gs-${nf}d"; bad=1; fi
done
[ "$bad" -eq 0 ] || exit 1

if sudo grep -qi 'PFCP associated' /usr/local/var/log/open5gs/smf.log 2>/dev/null; then
    ok "SMF is associated with the UPF"
else
    warn "SMF not associated with the UPF yet. Check the UPF Pi: scripts/verify-upf.sh, and tail /usr/local/var/log/open5gs/smf.log"
fi
