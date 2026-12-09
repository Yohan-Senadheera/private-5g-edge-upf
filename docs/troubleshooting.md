# Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Static IP in `dhcpcd.conf` ignored | The Pi OS desktop image uses NetworkManager | Use `nmcli` (see the runbook) |
| Build stops on talloc, CMake, flex, gcrypt or SCTP symbols | Missing packages | `scripts/01-install-deps.sh` installs all of them |
| `open5gs-upfd` exits: "cannot bind" / "Cannot assign requested address" | `UPF_IP` is not on the Pi (DHCP changed it, or the wrong interface) | `ip -4 addr`, fix the static IP or `UPF_IP`, then rerun `03-configure-upf.sh` |
| UPF up, but the SMF never associates | The SMF does not list this UPF, a firewall blocks UDP 8805, or the address is wrong | Check `smf.pfcp.client.upf` on the SMF, run `tcpdump -ni any udp port 8805` on both ends |
| UE gets an IP, but ping fails; GTP-U packets arrive at the Pi | Forwarding or NAT | `sudo edge-upf-net status`. Docker sets the FORWARD policy to DROP; the script adds ACCEPT rules for `ogstun`. Check `UPF_EGRESS_IF` |
| UE gets an IP, but no GTP-U packets at the Pi | N3 routing: the gNB cannot reach `UPF_IP:2152` | Ping `UPF_IP` from the gNB host; check `gtpIp` in `gnb.yaml` |
| UE registration fails ("authentication failure") | Subscriber K/OPc differ from `ue.yaml` | Rerun `scripts/cp/13-add-subscriber.sh` |
| MongoDB container exits on the Pi 5 | 16K-page kernel | Add `kernel=kernel8.img` to `/boot/firmware/config.txt`, reboot, check `getconf PAGESIZE` is 4096 |
| MongoDB 7 "illegal instruction" | Pi 4 CPU (ARMv8.0) | `10-setup-mongo.sh` picks 4.4 on a Pi 4. Use the Pi 5 as the control plane node |
| After a reboot, NAT goes out of `wlan0` and not `eth0` | `UPF_EGRESS_IF` is empty and the default route changed | Set `UPF_EGRESS_IF=eth0` in `/etc/edge-upf/edge-upf.env` |
| RKE2 on the server: "not a member of the etcd cluster" | The node IP changed since install | `rke2-uninstall.sh`, then remove `/var/lib/rancher /etc/rancher /var/lib/etcd` and reinstall. Keep the server IP fixed |
| SD-Core Helm install: "context deadline exceeded" | Helm timeout (2m30s) shorter than the pod start time | Raise the timeout in the OnRamp role, or rerun |

Useful logs:

```bash
journalctl -u open5gs-upfd -f                        # UPF (Pi 4)
tail -f /usr/local/var/log/open5gs/{amf,smf}.log     # control plane (Pi 5)
lab/generated/logs/{gnb,ue,ping}.log                 # last e2e run
```
