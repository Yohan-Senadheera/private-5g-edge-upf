# Edge UPF on Raspberry Pi 4: home phase runbook

Original runbook dated 18 April 2026, by Yohan Senadheera and Pavani Pathirana. This is the record of what was done by hand. The scripts in this repo now do the same steps (see the mapping at the end).

## Result of the home phase

A Raspberry Pi 4 Model B ran as a standalone Open5GS UPF on the home network:

- Raspberry Pi OS 64-bit (Debian 13, full desktop image), with SSH
- a static IP set through NetworkManager
- IPv4 forwarding on
- Docker installed and checked (arm64)
- Open5GS built from source on ARM64 and installed in `/usr/local`
- `upf.yaml` backed up, the `ogstun` tunnel created (`10.45.0.1/16`), and a NAT rule added
- `open5gs-upfd` started: PFCP on `127.0.0.7:8805`, GTP-U on `127.0.0.7:2152`, "UPF initialize...done"
- a systemd unit created and enabled

Not done: connecting the Pi to the lab network, PFCP association with the real SMF, and GTP-U traffic from the gNB.

## Why the work was split into home and lab phases

At home the Pi was on `192.168.1.x`, and the university core is on `10.40.16.x`. The Pi could not reach the SMF, and the gNB could not reach the Pi. So the home phase prepared and checked the node, and the integration has to happen in the lab.

## Steps

### Static IP (the desktop image uses NetworkManager)

Editing `/etc/dhcpcd.conf` had no effect. This worked:

```bash
nmcli connection show
sudo nmcli connection modify "<wifi-connection-name>" \
  ipv4.addresses 192.168.1.50/24 ipv4.gateway 192.168.1.1 \
  ipv4.dns "8.8.8.8 1.1.1.1" ipv4.method manual
sudo nmcli connection down "<wifi-connection-name>" && sudo nmcli connection up "<wifi-connection-name>"
```

### IP forwarding

Set `net.ipv4.ip_forward=1` in `/etc/sysctl.conf`, run `sudo sysctl -p`, and check that `cat /proc/sys/net/ipv4/ip_forward` prints `1`.

### Why a native build and not a container

ARM64 images for the UPF were uncertain, and a native build is easier to debug. Only the UPF binary from the build is used on this node.

### Build

```bash
git clone https://github.com/open5gs/open5gs && cd open5gs
meson setup build && ninja -C build && sudo ninja -C build install
```

The build failed several times for missing packages. Each one, with its fix:

| Error | Fix |
|---|---|
| dependency `talloc` missing | `libtalloc-dev` |
| prometheus-client-c cannot find CMake | `cmake` |
| freeDiameter: `flex` not found | `flex bison` |
| freeDiameter: gcrypt missing | `libgcrypt20-dev` |
| `MSG_NOTIFICATION`, `sctp_bindx`, `SCTP_EVENTS` undefined | `libsctp-dev lksctp-tools` |

The build succeeded at `[4019/4019] Linking target tests/transfer/transfer-error`.

### Tunnel and NAT

```bash
sudo ip tuntap add name ogstun mode tun
sudo ip addr add 10.45.0.1/16 dev ogstun
sudo ip link set ogstun up
sudo iptables -t nat -A POSTROUTING -s 10.45.0.0/16 -o wlan0 -j MASQUERADE
```

These commands do not survive a reboot. `scripts/edge-upf-net.sh` and `edge-upf-net.service` fix that.

### Run

```bash
sudo /usr/local/bin/open5gs-upfd -c /usr/local/etc/open5gs/upf.yaml
```

## Lab steps planned in the runbook

1. Connect the Pi to the faculty network by Ethernet (`eth0`, an address in `10.40.16.x`).
2. In `upf.yaml`, set the PFCP and GTP-U server addresses to the Pi's lab IP.
3. Point the SMF and UPF at each other.
4. Move NAT from `wlan0` to `eth0`.
5. Restart the UPF and watch `journalctl -u open5gs-upfd -f`.
6. Run `sudo tcpdump -i eth0 udp port 8805` and wait for the PFCP association.

Open questions from the runbook: the Pi's lab IP, the SMF PFCP IP, whether the UE subnet stays `10.45.0.0/16`, whether the gNB will send N3 straight to the Pi, and the current SMF config.

## Manual step to script

| Manual step | Script |
|---|---|
| packages, including the five found missing | `scripts/01-install-deps.sh` |
| clone and build, then install | `scripts/02-build-open5gs.sh` (pinned version) |
| edit and back up `upf.yaml` | `scripts/03-configure-upf.sh` (keeps `upf.yaml.orig`) |
| forwarding, `ogstun`, NAT | `scripts/edge-upf-net.sh` through `edge-upf-net.service` |
| systemd unit | `systemd/open5gs-upfd.service` |
| checks | `scripts/verify-upf.sh` |
