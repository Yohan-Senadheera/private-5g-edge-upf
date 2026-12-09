#!/usr/bin/env bash
# Builds Open5GS from source and installs it under /usr/local.
# Takes about 30-40 minutes on a Pi 4 and less on a Pi 5.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"
load_env
need_sudo

src="$SRC_DIR/open5gs"
mkdir -p "$SRC_DIR"
if [ ! -d "$src/.git" ]; then
    git clone https://github.com/open5gs/open5gs "$src"
fi
git -C "$src" fetch --tags --quiet
git -C "$src" checkout --quiet "$OPEN5GS_VERSION"
info "Building Open5GS $(git -C "$src" describe --tags)"

cd "$src"
if [ -d build ]; then
    meson setup --reconfigure build
else
    meson setup build
fi
ninja -C build -j"$(nproc)"
sudo ninja -C build install
sudo ldconfig
sudo mkdir -p /usr/local/var/log/open5gs

"$O5GS_BIN/open5gs-upfd" -v >/dev/null 2>&1 || true
[ -x "$O5GS_BIN/open5gs-upfd" ] || die "open5gs-upfd was not installed"
ok "Open5GS installed: $(compgen -G "$O5GS_BIN/open5gs-*" | wc -l) daemons in $O5GS_BIN"
