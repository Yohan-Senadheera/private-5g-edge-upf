#!/usr/bin/env bash
# Configures the Open5GS 5G control plane on the CP node so that:
#   - the AMF listens for the gNB (N2) on CP_IP
#   - the SMF speaks PFCP (N4) from CP_IP to the edge UPF at UPF_IP
# The UPF bundled with Open5GS is not used on this node.
set -euo pipefail
. "$(dirname "$0")/../lib/common.sh"
load_env
need_sudo
: "${CP_IP:?CP_IP not set}"

edit() { # edit <file> then pairs of PATH VALUE
    local cfg="$O5GS_ETC/$1"; shift
    [ -f "$cfg" ] || die "$cfg not found. Run 02-build-open5gs.sh first."
    [ -f "$cfg.orig" ] || sudo cp "$cfg" "$cfg.orig"
    local tmp; tmp="$(mktemp)"
    cp "$cfg.orig" "$tmp"
    while [ $# -gt 0 ]; do yamlset "$tmp" "$1" "$2"; shift 2; done
    sudo install -m 0644 "$tmp" "$cfg"
    rm -f "$tmp"
    ok "Wrote $cfg"
}

edit amf.yaml \
    'amf.ngap.server' "[{\"address\": \"$CP_IP\"}]"

edit smf.yaml \
    'smf.pfcp.server' "[{\"address\": \"$CP_IP\"}]" \
    'smf.pfcp.client.upf' "[{\"address\": \"$UPF_IP\"}]" \
    'smf.session' "[{\"subnet\": \"$UE_SUBNET\", \"gateway\": \"$UE_GATEWAY\"}]" \
    'smf.dns' '["8.8.8.8", "8.8.4.4"]'

info "AMF N2 on $CP_IP:38412. SMF N4 on $CP_IP:8805 -> UPF $UPF_IP:8805. UE pool $UE_SUBNET."
info "PLMN stays at the Open5GS test default 999/70, TAC 1, SST 1 (matches UERANSIM)."
