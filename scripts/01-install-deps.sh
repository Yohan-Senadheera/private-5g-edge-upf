#!/usr/bin/env bash
# Installs build and debug packages. Includes every package that was found
# missing during the first Pi 4 build (talloc, cmake, flex/bison, gcrypt, sctp).
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"
need_sudo

sudo apt-get update
sudo apt-get install -y \
    build-essential git meson ninja-build cmake flex bison pkg-config \
    python3-pip python3-setuptools python3-wheel python3-yaml \
    libsctp-dev lksctp-tools libgnutls28-dev libgcrypt20-dev libssl-dev \
    libmongoc-dev libbson-dev libyaml-dev libnghttp2-dev libmicrohttpd-dev \
    libcurl4-gnutls-dev libtins-dev libtalloc-dev \
    iproute2 iptables tcpdump iperf3 net-tools curl htop

# libidn has a different package name on newer Debian releases.
sudo apt-get install -y --no-install-recommends libidn-dev 2>/dev/null \
    || sudo apt-get install -y --no-install-recommends libidn11-dev

ok "Dependencies installed"
