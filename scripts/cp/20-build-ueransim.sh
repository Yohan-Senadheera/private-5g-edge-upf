#!/usr/bin/env bash
# Builds UERANSIM (simulated gNB and UE) on the CP node.
set -euo pipefail
. "$(dirname "$0")/../lib/common.sh"
load_env
need_sudo

sudo apt-get install -y make gcc g++ cmake libsctp-dev lksctp-tools iproute2

src="$SRC_DIR/UERANSIM"
mkdir -p "$SRC_DIR"
[ -d "$src/.git" ] || git clone https://github.com/aligungr/UERANSIM "$src"
git -C "$src" fetch --tags --quiet
git -C "$src" checkout --quiet "$UERANSIM_VERSION"
make -C "$src" -j"$(nproc)"
[ -x "$src/build/nr-gnb" ] && [ -x "$src/build/nr-ue" ] || die "UERANSIM build failed"
ok "UERANSIM $UERANSIM_VERSION built in $src/build"
