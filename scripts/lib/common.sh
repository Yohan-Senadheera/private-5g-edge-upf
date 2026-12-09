#!/usr/bin/env bash
# Shared helpers. Source this file; do not run it.

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="${ENV_FILE:-${REPO_ROOT}/config/edge-upf.env}"
# shellcheck disable=SC2034  # used by the scripts that source this file
O5GS_ETC=/usr/local/etc/open5gs
# shellcheck disable=SC2034
O5GS_BIN=/usr/local/bin

info() { printf '\033[1;34m[INFO]\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[ OK ]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[WARN]\033[0m %s\n' "$*"; }
fail() { printf '\033[1;31m[FAIL]\033[0m %s\n' "$*"; }
die()  { fail "$*"; exit 1; }

load_env() {
    [ -f "$ENV_FILE" ] || die "Missing $ENV_FILE. Copy config/edge-upf.env.example to config/edge-upf.env and edit it."
    # shellcheck source=/dev/null
    . "$ENV_FILE"
    : "${UPF_IP:?UPF_IP not set in $ENV_FILE}"
    : "${UE_SUBNET:?UE_SUBNET not set}"
    : "${UE_GATEWAY:?UE_GATEWAY not set}"
    SMF_IP="${SMF_IP:-${CP_IP:-}}"
    SRC_DIR="${SRC_DIR:-$HOME/src}"
}

# Interface of the default route, used for NAT when UPF_EGRESS_IF is empty.
default_egress_if() {
    ip route get 8.8.8.8 2>/dev/null | awk '{for (i = 1; i <= NF; i++) if ($i == "dev") { print $(i + 1); exit }}'
}

# Prefix length of a CIDR, for example 16 from 10.45.0.0/16.
cidr_prefix() { echo "${1#*/}"; }

has_ip() { ip -4 -o addr show | awk '{print $4}' | cut -d/ -f1 | grep -qx "$1"; }

need_sudo() { sudo -v || die "sudo is required"; }

yamlset() { python3 "${REPO_ROOT}/scripts/lib/yamlset.py" "$@"; }
