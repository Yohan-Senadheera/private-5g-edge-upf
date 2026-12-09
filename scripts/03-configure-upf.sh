#!/usr/bin/env bash
# Writes upf.yaml for the edge UPF from config/edge-upf.env.
# The first run keeps the shipped file as upf.yaml.orig.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"
load_env
need_sudo

cfg="$O5GS_ETC/upf.yaml"
[ -f "$cfg" ] || die "$cfg not found. Run 02-build-open5gs.sh first."
[ -f "$cfg.orig" ] || sudo cp "$cfg" "$cfg.orig"

tmp="$(mktemp)"
cp "$cfg.orig" "$tmp"
yamlset "$tmp" 'upf.pfcp.server' "[{\"address\": \"$UPF_IP\"}]"
yamlset "$tmp" 'upf.pfcp.client' 'null'
yamlset "$tmp" 'upf.gtpu.server' "[{\"address\": \"$UPF_IP\"}]"
yamlset "$tmp" 'upf.session' "[{\"subnet\": \"$UE_SUBNET\", \"gateway\": \"$UE_GATEWAY\"}]"
yamlset "$tmp" 'upf.metrics.server' "[{\"address\": \"$UPF_IP\", \"port\": 9090}]"
sudo install -m 0644 "$tmp" "$cfg"
rm -f "$tmp"

info "PFCP (N4) and GTP-U (N3) on $UPF_IP, UE pool $UE_SUBNET, metrics on $UPF_IP:9090"
info "The SMF starts the PFCP association, so the SMF must list $UPF_IP as a UPF."
ok "Wrote $cfg"
