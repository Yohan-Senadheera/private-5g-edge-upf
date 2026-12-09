#!/usr/bin/env bash
# End-to-end test: simulated UE -> simulated gNB -> edge UPF (other Pi) -> Internet.
# Run on the CP node. Pass --keep to leave the gNB and UE running afterwards.
set -uo pipefail
. "$(dirname "$0")/../lib/common.sh"
load_env
need_sudo

bin="$SRC_DIR/UERANSIM/build"
gen="$REPO_ROOT/lab/generated"
logs="$REPO_ROOT/lab/generated/logs"
mkdir -p "$logs"
keep=0; [ "${1:-}" = --keep ] && keep=1

# shellcheck disable=SC2329  # called by trap
cleanup() {
    [ "$keep" -eq 1 ] && { info "Left running. Stop with: sudo pkill nr-ue; sudo pkill nr-gnb"; return; }
    sudo pkill -f "$bin/nr-ue" 2>/dev/null; sudo pkill -f "$bin/nr-gnb" 2>/dev/null
}
trap cleanup EXIT

sudo pkill -f "$bin/nr-ue" 2>/dev/null; sudo pkill -f "$bin/nr-gnb" 2>/dev/null; sleep 1

info "Starting gNB"
# shellcheck disable=SC2024  # log file stays owned by the user
sudo "$bin/nr-gnb" -c "$gen/gnb.yaml" >"$logs/gnb.log" 2>&1 &
for _ in $(seq 1 15); do grep -q 'NG Setup procedure is successful' "$logs/gnb.log" && break; sleep 1; done
grep -q 'NG Setup procedure is successful' "$logs/gnb.log" \
    && ok "gNB connected to the AMF (N2)" \
    || die "gNB could not reach the AMF at $CP_IP:38412. See $logs/gnb.log"

info "Starting UE"
# shellcheck disable=SC2024
sudo "$bin/nr-ue" -c "$gen/ue.yaml" >"$logs/ue.log" 2>&1 &
for _ in $(seq 1 30); do ip link show uesimtun0 >/dev/null 2>&1 && break; sleep 1; done
grep -q 'Initial Registration is successful' "$logs/ue.log" \
    && ok "UE registered" \
    || die "UE registration failed. See $logs/ue.log and /usr/local/var/log/open5gs/amf.log"
ip link show uesimtun0 >/dev/null 2>&1 \
    && ok "PDU session up: uesimtun0 $(ip -4 -br addr show uesimtun0 | awk '{print $3}')" \
    || die "No PDU session. Check that the SMF is associated with the UPF: grep 'PFCP associated' /usr/local/var/log/open5gs/smf.log"

info "Pinging 8.8.8.8 through the edge UPF"
ping -I uesimtun0 -c 5 -W 3 8.8.8.8 >"$logs/ping.log" 2>&1
tail -2 "$logs/ping.log"
received="$(grep -oE '[0-9]+ received' "$logs/ping.log" | cut -d' ' -f1)"
if [ "${received:-0}" -gt 0 ]; then
    ok "END-TO-END PASS: user plane goes UE -> gNB -> UPF $UPF_IP -> Internet ($received/5 replies)"
    exit 0
fi
fail "Ping through the UPF failed."
info "On the UPF Pi run: sudo scripts/verify-upf.sh --capture 20  (while re-running this test)"
info "No GTP-U packets on the UPF = N3 routing problem. GTP-U in but no reply = NAT/forwarding problem."
exit 1
