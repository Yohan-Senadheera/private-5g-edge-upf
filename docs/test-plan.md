# Test plan

Record each run in the results table at the bottom: date, who ran it, the commit, pass or fail, and a link to the logs or pcap.

## Stage 1: UPF node on its own (Pi 4)

| ID | Test | How | Pass when |
|---|---|---|---|
| U1 | Preflight | `scripts/00-preflight.sh upf` | ends with "Preflight passed" |
| U2 | Build | `scripts/02-build-open5gs.sh` | `open5gs-upfd` in `/usr/local/bin` |
| U3 | Service up | `make upf` | `verify-upf.sh` prints no FAIL |
| U4 | Survives reboot | `sudo reboot`, then `make upf-verify` | no FAIL, and nothing was done by hand |
| U5 | Restarts on crash | `sudo pkill -9 open5gs-upfd`, wait 5 s, `make upf-verify` | the service is active again |
| U6 | Metrics | `curl http://UPF_IP:9090/metrics` | Prometheus text is returned |

## Stage 2: two-Pi home lab (Pi 5 control plane, Pi 4 UPF)

| ID | Test | How | Pass when |
|---|---|---|---|
| L1 | 5GC up | `make cp` | all 10 NFs show "running" |
| L2 | PFCP association | `grep 'PFCP associated' /usr/local/var/log/open5gs/smf.log` on the Pi 5, and `make upf-verify` on the Pi 4 | both sides show the association |
| L3 | NG Setup | `make e2e` | "gNB connected to the AMF (N2)" |
| L4 | Registration | `make e2e` | "UE registered" |
| L5 | PDU session | `make e2e` | `uesimtun0` has an address in `UE_SUBNET` |
| L6 | User plane | `make e2e` | "END-TO-END PASS" |
| L7 | Traffic is on the Pi 4 | `scripts/verify-upf.sh --capture 20` on the Pi 4 during `make e2e` | PFCP and GTP-U packets counted > 0 |
| L8 | UPF loss and recovery | `sudo systemctl restart open5gs-upfd` on the Pi 4 during `make e2e --keep` | the association comes back; record how long the ping is lost |

## Stage 3: university network

| ID | Test | Pass when |
|---|---|---|
| S1 | Pi reachable on `10.40.16.x` from the server | ping both ways |
| S2 | PFCP association with the SD-Core SMF | the SMF and UPF logs show the association, and tcpdump on 8805 shows Association Setup Request and Response |
| S3 | gNBsim (or UERANSIM) session through the Pi UPF | the UE gets an IP from the Pi's pool and ping works |
| S4 | Real gNB and phone | the phone browses; GTP-U packets on the Pi |

## Measurements (the result the report needs)

| ID | Measurement | Tool |
|---|---|---|
| M1 | RTT UE to 8.8.8.8, central UPF vs edge UPF | `ping -I uesimtun0 -c 100` |
| M2 | Throughput through the UPF | `iperf3 -c <server> -B <ue-ip>` from the UE side, both directions |
| M3 | Pi CPU, RAM and temperature under M2 | `htop`, `vcgencmd measure_temp` |
| M4 | Pi 4 vs Pi 5 as the UPF | repeat M1 to M3 |

## Results

| Date | ID | Who | Commit | Result | Notes / logs |
|---|---|---|---|---|---|
| | | | | | |
