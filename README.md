# Private 5G: Edge UPF on Raspberry Pi

Part of the private 5G network built by the Faculty of Engineering, University of Peradeniya, with SLT Mobitel. This repo covers the **edge UPF**: an Open5GS User Plane Function on a Raspberry Pi, so that user traffic can break out at the edge instead of going through the central UPF on the university server.

```
                 N2 (NGAP/SCTP 38412)
   UE ── gNB ───────────────────────────► AMF ─┐
          │                                    │ SBI
          │ N3 (GTP-U, UDP 2152)               SMF   (control plane node)
          ▼                                    │
   ┌─────────────────┐   N4 (PFCP, UDP 8805)   │
   │ Edge UPF (Pi 4) │ ◄───────────────────────┘
   │ ogstun + NAT    │ ──► Internet / local network
   └─────────────────┘
```

## Status

| Part | State |
|---|---|
| Open5GS built from source on a Pi 4 (ARM64), UPF starts locally | Done, April 2026 ([runbook](docs/home-phase-runbook.md)) |
| Setup turned into scripts and systemd units that survive a reboot | In this repo, **not yet run on hardware** |
| Two-Pi home lab: Pi 5 control plane + UERANSIM, Pi 4 edge UPF, end-to-end ping | Scripts in this repo, **to be tested** |
| Edge UPF joined to the university core (SD-Core on `10.40.16.x`) | Not done ([plan](docs/university-integration.md)) |
| Real gNB and phone through the edge UPF | Not done |

## Test it in three stages

**Stage 1: one Pi (the UPF on its own).** On the Pi 4:

```bash
git clone https://github.com/Yohan-Senadheera/private-5g-edge-upf && cd private-5g-edge-upf
cp config/edge-upf.env.example config/edge-upf.env   # set UPF_IP and CP_IP
make upf          # preflight, deps, build Open5GS, configure, systemd, verify
sudo reboot       # then:
make upf-verify   # everything must still pass after the reboot
```

**Stage 2: two Pis at home (full 5G call flow, no radio needed).** Put the Pi 5 and the Pi 4 on the same network. On the Pi 5, with the same `config/edge-upf.env`:

```bash
make cp           # Open5GS 5GC without a UPF, MongoDB, UERANSIM, test subscriber
make e2e          # UE registers, PDU session through the Pi 4 UPF, ping 8.8.8.8
```

To confirm the traffic really goes through the Pi 4, run `scripts/verify-upf.sh --capture 20` on the Pi 4 while `make e2e` runs. It should see PFCP (8805) and GTP-U (2152) packets.

**Stage 3: university core.** Connect the Pi 4 to the lab network and point the SD-Core SMF at it. See [docs/university-integration.md](docs/university-integration.md).

The full list of test cases, with what counts as a pass, is in [docs/test-plan.md](docs/test-plan.md).

## Hardware

| Role | Board | Why |
|---|---|---|
| Edge UPF | Raspberry Pi 4 Model B (4 GB+) | The target edge device. Any 64-bit Pi or Debian/Ubuntu box also works. |
| Control plane + RAN simulator | Raspberry Pi 5 | MongoDB 5+ needs ARMv8.2, which the Pi 5 has and the Pi 4 does not. Use the 4K-page kernel (`kernel=kernel8.img`). |

## Layout

```
config/edge-upf.env.example   the only file you edit (IPs, UE pool, versions)
scripts/00..04, verify-upf.sh edge UPF node
scripts/edge-upf-net.sh       ogstun + forwarding + NAT, run by systemd at boot
scripts/cp/                   control plane node and UERANSIM, e2e test
systemd/                      units for the UPF node
docs/                         runbook, test plan, university integration, troubleshooting
```

## Credits

Edge UPF work and runbook: Yohan Senadheera and Pavani Pathirana. The central core, the RAN and the server were the work of the wider project team.

Built on [Open5GS](https://github.com/open5gs/open5gs) and [UERANSIM](https://github.com/aligungr/UERANSIM).
