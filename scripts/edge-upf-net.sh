#!/usr/bin/env bash
# Sets up (or removes) the networking the UPF needs. Safe to run many times.
# Installed as /usr/local/sbin/edge-upf-net and run by edge-upf-net.service
# before open5gs-upfd, so everything comes back after a reboot.
#
# Usage: edge-upf-net up|down|status
set -euo pipefail

ENV_FILE="${ENV_FILE:-/etc/edge-upf/edge-upf.env}"
# shellcheck source=/dev/null
. "$ENV_FILE"
: "${UE_SUBNET:?}" "${UE_GATEWAY:?}"
TUN=ogstun
PREFIX="${UE_SUBNET#*/}"

egress() {
    if [ -n "${UPF_EGRESS_IF:-}" ]; then echo "$UPF_EGRESS_IF"; return; fi
    ip route get 8.8.8.8 2>/dev/null | awk '{for (i = 1; i <= NF; i++) if ($i == "dev") { print $(i + 1); exit }}'
}

rule() { # rule add|del <iptables args...>
    local action="$1"; shift
    if iptables -C "$@" 2>/dev/null; then
        [ "$action" = del ] && iptables -D "$@"
    else
        [ "$action" = add ] && iptables -I "$@"
    fi
    return 0
}

up() {
    local out; out="$(egress)"
    [ -n "$out" ] || { echo "edge-upf-net: no egress interface yet" >&2; exit 1; }

    sysctl -qw net.ipv4.ip_forward=1
    ip link show "$TUN" >/dev/null 2>&1 || ip tuntap add name "$TUN" mode tun
    ip addr show dev "$TUN" | grep -q " $UE_GATEWAY/" || ip addr add "$UE_GATEWAY/$PREFIX" dev "$TUN"
    ip link set "$TUN" up

    # NAT UE traffic out of the egress interface.
    rule add POSTROUTING -t nat -s "$UE_SUBNET" -o "$out" -j MASQUERADE
    # Docker sets the FORWARD policy to DROP; allow UE traffic explicitly.
    rule add FORWARD -i "$TUN" -j ACCEPT
    rule add FORWARD -o "$TUN" -j ACCEPT
    echo "edge-upf-net: $TUN $UE_GATEWAY/$PREFIX up, NAT via $out"
}

down() {
    local out; out="$(egress)"
    [ -n "$out" ] && rule del POSTROUTING -t nat -s "$UE_SUBNET" -o "$out" -j MASQUERADE
    rule del FORWARD -i "$TUN" -j ACCEPT
    rule del FORWARD -o "$TUN" -j ACCEPT
    ip link show "$TUN" >/dev/null 2>&1 && ip link del "$TUN"
    echo "edge-upf-net: removed"
}

status() {
    echo "ip_forward=$(cat /proc/sys/net/ipv4/ip_forward)"
    ip -br addr show dev "$TUN" 2>/dev/null || echo "$TUN missing"
    iptables -t nat -S POSTROUTING | grep -- "$UE_SUBNET" || echo "no NAT rule"
    iptables -S FORWARD | grep -- "$TUN" || echo "no FORWARD rules"
}

case "${1:-}" in
    up) up ;;
    down) down ;;
    status) status ;;
    *) echo "Usage: $0 up|down|status" >&2; exit 2 ;;
esac
