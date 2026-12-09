#!/usr/bin/env bash
# Checks the edge UPF and prints PASS/FAIL for each item.
# Usage: scripts/verify-upf.sh [--capture SECONDS]
#   --capture  also records N4 (udp/8805) and N3 (udp/2152) packets to a pcap
set -uo pipefail
. "$(dirname "$0")/lib/common.sh"
load_env

capture=0
[ "${1:-}" = --capture ] && capture="${2:-30}"
pass=0; failed=0
check() { # check "description" command...
    local d="$1"; shift
    if "$@" >/dev/null 2>&1; then ok "$d"; pass=$((pass+1)); else fail "$d"; failed=$((failed+1)); fi
}

check "open5gs-upfd binary installed" test -x "$O5GS_BIN/open5gs-upfd"
check "edge-upf-net.service active" systemctl is-active --quiet edge-upf-net.service
check "open5gs-upfd.service active" systemctl is-active --quiet open5gs-upfd.service
check "services enabled at boot" systemctl is-enabled --quiet open5gs-upfd.service
check "IPv4 forwarding is on" grep -qx 1 /proc/sys/net/ipv4/ip_forward
check "ogstun is up with $UE_GATEWAY" sh -c "ip -br addr show dev ogstun | grep -q '$UE_GATEWAY/'"
check "NAT rule for $UE_SUBNET" sh -c "sudo iptables -t nat -S POSTROUTING | grep -q -- '$UE_SUBNET'"
check "FORWARD allows ogstun traffic" sh -c "sudo iptables -S FORWARD | grep -q -- '-i ogstun -j ACCEPT'"
check "PFCP (N4) listening on $UPF_IP:8805" sh -c "ss -lun | grep -q '$UPF_IP:8805'"
check "GTP-U (N3) listening on $UPF_IP:2152" sh -c "ss -lun | grep -q '$UPF_IP:2152'"
check "metrics on http://$UPF_IP:9090/metrics" curl -sf -m 3 "http://$UPF_IP:9090/metrics"

if sudo journalctl -u open5gs-upfd --no-pager -n 500 2>/dev/null | grep -qi 'PFCP associated'; then
    ok "PFCP association with the SMF seen in the log"; pass=$((pass+1))
else
    warn "No PFCP association in the log yet (expected until the SMF is configured with $UPF_IP)"
fi

if [ "$capture" -gt 0 ]; then
    out="/tmp/edge-upf-$(date +%Y%m%d-%H%M%S).pcap"
    info "Capturing N4 and N3 for ${capture}s to $out"
    sudo timeout "$capture" tcpdump -ni any -w "$out" 'udp port 8805 or udp port 2152' || true
    info "Packets: PFCP $(sudo tcpdump -nr "$out" udp port 8805 2>/dev/null | wc -l), GTP-U $(sudo tcpdump -nr "$out" udp port 2152 2>/dev/null | wc -l)"
fi

echo
[ "$failed" -eq 0 ] && ok "$pass checks passed" || die "$failed check(s) failed, $pass passed. See docs/troubleshooting.md"
