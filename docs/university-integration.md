# Stage 3: joining the university core

The central core on the university server is **Aether SD-Core** (Helm chart `aether/sd-core` 2.2.8 on RKE2, deployed with Aether OnRamp). The edge UPF here is an **Open5GS** UPF. Both use the standard PFCP (N4) and GTP-U (N3), but this pairing **has not been tested**. Treat the steps below as a plan to verify, not a known recipe.

## Known values (from the 2025 deployment notes)

| Item | Value |
|---|---|
| Server node | `10.40.16.194` |
| AMF N2 (SCTP load balancer) | `10.40.16.195:38412` |
| SD-Core UPF mode | `af_packet`; access subnet `192.168.252.0/24`, core subnet `192.168.250.0/24` |
| SD-Core UE pool | `192.168.100.0/24` |
| Namespace | `aether-5gc` (SMF service `smf`, PFCP 8805/UDP) |

Check that these are still current before you start (`kubectl -n aether-5gc get pods,svc`).

## Plan A: SD-Core SMF with the Pi UPF

1. **Network.** Connect the Pi by Ethernet to `10.40.16.x`. Set `UPF_IP` to its lab address and `SMF_IP` to the address the SMF's PFCP traffic will come from. Find that address: the SMF runs in a pod, so check which node IP or NAT address its PFCP packets leave from (`tcpdump` on the server).
2. **UPF.** On the Pi, run `scripts/03-configure-upf.sh` and `scripts/04-install-upf-service.sh`, then `make upf-verify`.
3. **UE pool.** Use a pool that does not clash with the SD-Core pool, for example `UE_SUBNET=10.45.0.0/16`, and make the SD-Core slice for the Pi use the same pool.
4. **Point a slice at the Pi.** In SD-Core, the UPF is chosen per network slice. In the OnRamp values file (`deps/5gc/roles/core/templates/sdcore-5g-values.yaml`), find the `omec-sub-provision` / simapp `network-slices` section and set that slice's `upf-name` to the Pi's IP and `upf-port` to `8805`. Set the device group's UE IP pool to `UE_SUBNET`. Redeploy with `make aether-5gc-install`, using a longer Helm timeout; the default 2m30s timed out before. **Verify:** the exact key names for chart 2.2.8, by reading the values file on the server.
5. **Routing.** The SMF pod must reach `UPF_IP:8805`, and the gNB (or gNBsim) must reach `UPF_IP:2152`. The OnRamp "router" role routes N3 to the default UPF on the access subnet; the Pi is not on that subnet, so add a route or put the Pi on the access subnet.
6. **Test.** Use gNBsim (already deployed as SimApp/gnbsim) first, then the real gNB. Watch `scripts/verify-upf.sh --capture 60` on the Pi.

Success: PFCP Association Setup Request and Response in the capture, a PFCP Session Establishment when a UE attaches, and GTP-U packets.

## Plan B: Open5GS control plane at the university

If SD-Core and the Open5GS UPF do not work together, run the stage-2 control plane (the Pi 5, or a VM) on the lab network instead of at home. This is a known-working pairing (Open5GS SMF with Open5GS UPF), and it can connect to the real gNB through the same AMF settings. It does not use SD-Core, so agree on it with the team first.

## Do not

- Change the shared SD-Core deployment without telling the team. Take a copy of the values file first.
- Reuse the shared default passwords from the old docs. Use your own user and SSH keys.
