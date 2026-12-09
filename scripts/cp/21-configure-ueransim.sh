#!/usr/bin/env bash
# Writes gnb.yaml and ue.yaml into lab/generated/ from the UERANSIM
# Open5GS examples, pointing the gNB at the AMF on CP_IP.
set -euo pipefail
. "$(dirname "$0")/../lib/common.sh"
load_env
: "${CP_IP:?CP_IP not set}"

src="$SRC_DIR/UERANSIM/config"
out="$REPO_ROOT/lab/generated"
mkdir -p "$out"

sed -e "s/^linkIp: .*/linkIp: 127.0.0.1/" \
    -e "s/^ngapIp: .*/ngapIp: $CP_IP/" \
    -e "s/^gtpIp: .*/gtpIp: $CP_IP/" \
    -e "/^amfConfigs:/,/^[^ -]/ s/address: .*/address: $CP_IP/" \
    "$src/open5gs-gnb.yaml" >"$out/gnb.yaml"

cp "$src/open5gs-ue.yaml" "$out/ue.yaml"

grep -q "address: $CP_IP" "$out/gnb.yaml" || die "Could not set the AMF address in gnb.yaml"
ok "Wrote $out/gnb.yaml (gNB N2 and N3 on $CP_IP, AMF $CP_IP:38412)"
ok "Wrote $out/ue.yaml ($(grep -E '^supi:' "$out/ue.yaml"))"
