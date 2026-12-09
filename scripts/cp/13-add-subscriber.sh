#!/usr/bin/env bash
# Adds the simulated UE to the subscriber database, using the IMSI, K and
# OPc from lab/generated/ue.yaml so the two always match.
set -euo pipefail
. "$(dirname "$0")/../lib/common.sh"
load_env
need_sudo

ue="$REPO_ROOT/lab/generated/ue.yaml"
[ -f "$ue" ] || die "$ue not found. Run scripts/cp/21-configure-ueransim.sh first."
val() { grep -E "^$1:" "$ue" | head -1 | sed -E "s/^$1: *'?([^' ]*)'?.*/\1/"; }
imsi="$(val supi)"; imsi="${imsi#imsi-}"
key="$(val key)"
opc="$(val op)"
[ "$(val opType)" = OPC ] || die "ue.yaml opType must be OPC"

dbctl="$SRC_DIR/open5gs/misc/db/open5gs-dbctl"
[ -f "$dbctl" ] || die "$dbctl not found (it comes with the Open5GS source)"
sudo docker cp "$dbctl" open5gs-mongo:/tmp/open5gs-dbctl
# MongoDB 4.4 images ship the old 'mongo' shell instead of 'mongosh'.
sudo docker exec open5gs-mongo sh -c 'command -v mongosh >/dev/null || sed -i "s/mongosh/mongo/g" /tmp/open5gs-dbctl'

sudo docker exec open5gs-mongo bash /tmp/open5gs-dbctl remove "$imsi" >/dev/null 2>&1 || true
sudo docker exec open5gs-mongo bash /tmp/open5gs-dbctl add "$imsi" "$key" "$opc" >/dev/null
ok "Subscriber $imsi added (DNN internet, SST 1)"
