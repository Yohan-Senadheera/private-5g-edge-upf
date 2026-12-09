#!/usr/bin/env bash
# Checks the node before anything is installed.
# Usage: scripts/00-preflight.sh upf|cp
set -uo pipefail
. "$(dirname "$0")/lib/common.sh"

ROLE="${1:-}"
[ "$ROLE" = upf ] || [ "$ROLE" = cp ] || die "Usage: $0 upf|cp"
load_env
errors=0

model="$(tr -d '\0' </proc/device-tree/model 2>/dev/null || echo unknown)"
info "Board: $model"
# shellcheck disable=SC1091
info "OS: $(. /etc/os-release && echo "$PRETTY_NAME"), kernel $(uname -r)"

if [ "$(uname -m)" = aarch64 ]; then ok "64-bit ARM (aarch64)"; else
    warn "Architecture is $(uname -m). The scripts are written for 64-bit Raspberry Pi OS but also work on x86_64 Debian/Ubuntu."
fi

mem_mb=$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo)
disk_gb=$(df -Pk "$HOME" | awk 'NR==2 {print int($4/1024/1024)}')
info "RAM ${mem_mb} MB, free disk ${disk_gb} GB"
[ "$disk_gb" -ge 4 ] && ok "Disk space is enough for the Open5GS build" || { fail "Need at least 4 GB free disk"; errors=$((errors+1)); }

page=$(getconf PAGESIZE)
if [ "$ROLE" = cp ]; then
    if grep -qw atomics /proc/cpuinfo; then
        ok "CPU has ARMv8.1+ atomics: MongoDB 7 can run here"
    elif [ "$(uname -m)" = aarch64 ]; then
        warn "CPU has no ARMv8.1 atomics (Pi 4). MongoDB 4.4 will be used. A Pi 5 is the better control plane node."
    fi
    if [ "$page" -ne 4096 ]; then
        fail "Page size is $page. MongoDB fails on the Pi 5 16K-page kernel. Add 'kernel=kernel8.img' to /boot/firmware/config.txt and reboot."
        errors=$((errors+1))
    else
        ok "Page size 4096"
    fi
fi

if [ "$ROLE" = upf ]; then
    if has_ip "$UPF_IP"; then ok "UPF_IP $UPF_IP is on this host"; else
        fail "UPF_IP $UPF_IP is not on this host. Set a static IP or fix config/edge-upf.env"; errors=$((errors+1)); fi
    egress="${UPF_EGRESS_IF:-$(default_egress_if)}"
    [ -n "$egress" ] && ok "Egress interface for UE traffic: $egress" || { fail "No default route, cannot pick egress interface"; errors=$((errors+1)); }
    if [ -n "${SMF_IP:-}" ]; then
        if ping -c1 -W2 "$SMF_IP" >/dev/null 2>&1; then ok "SMF $SMF_IP answers ping"; else
            warn "SMF $SMF_IP does not answer ping (fine if it is not set up yet)"; fi
    fi
fi

if [ "$ROLE" = cp ]; then
    if has_ip "$CP_IP"; then ok "CP_IP $CP_IP is on this host"; else
        fail "CP_IP $CP_IP is not on this host"; errors=$((errors+1)); fi
    if ping -c1 -W2 "$UPF_IP" >/dev/null 2>&1; then ok "UPF $UPF_IP answers ping"; else
        warn "UPF $UPF_IP does not answer ping yet"; fi
fi

if [ "$errors" -gt 0 ]; then die "$errors problem(s) to fix first"; fi
ok "Preflight passed for role '$ROLE'"
