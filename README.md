# Wireless Clock Time Recovery

A facility's wall clocks are driven by a wireless clock transmitter. When Alberta moved to permanent UTC−6 in November 2026, the transmitter kept applying the old daylight-saving rules, and every clock in the building fell an hour behind.

The fix is normally a settings change in the vendor's configuration software. That software has reached **end of life and is no longer available**, and the vendor's only offer was a replacement transmitter, which wasn't in the budget. This project is my attempt to recover correct time **from the network side**, without vendor software, new hardware, or changes to the production network.

## Troubleshooting stages

| # | Stage | What I did | Result |
|---|---|---|---|
| 1 | [Device reconnaissance](docs/01-device-reconnaissance.md) | Bench test on an isolated network: Wireshark boot capture, nmap, NTP queries | Device keeps correct UTC; the hour comes from its DST rule. Only NTP and three proprietary UDP ports are open. |
| 2 | [Probing for a config channel](docs/02-config-channel-probing.md) | NTP control queries, unicast and broadcast UDP probes | Proprietary ports never answer. Found a small memory leak in the device's NTP replies. |
| 3 | [Hardware inspection and options](docs/03-hardware-and-options.md) | Opened the case, priced alternatives | Debug header present; chose not to go down the hardware route. |
| 4 | [DNS redirect capture](docs/04-dns-redirect-capture.md) | Isolated router segment, DHCP DNS pointed at a capture host, 57-minute cold-boot capture | No DNS or NTP requests from the device in that window. |
| 5 | [Time/DNS server build](docs/05-time-dns-server-build.md) | Dedicated Ubuntu server: single-client NTP, DNS query logging, default-deny firewall ([configs](configs/)) | Built and validated. |
| 6 | [24-hour observation](docs/06-extended-observation.md) | Server on the device's segment, logging for 24 hours | *In progress* |

## Current status

The device keeps accurate UTC but applies an outdated DST rule that can only be changed through the unavailable software. The clocks are an hour behind from November to March and correct the rest of the year. Stage 6 tests the last open question: whether the device ever asks the network for time on a longer schedule. If it does, the server built in stage 5 can answer it.

## Skills shown

Network segmentation · DHCP reservations and change impact analysis · Wireshark capture and display filters · nmap TCP/UDP service discovery · NTP protocol analysis · Linux server build and hardening (chrony, dnsmasq, ufw) · defence in depth · risk assessment and rollback planning · documenting negative results honestly

## Current setup

```mermaid
flowchart LR
    R["Router<br/>test segment"]
    S["Time/DNS server<br/>Ubuntu 24.04 LTS"]
    T["Clock transmitter"]
    C(["Wall clocks"])
    R --- S
    R --- T
    T -. "DNS lookups (logged)<br/>NTP, if requested" .-> S
    T -. "RF time broadcast" .-> C
```

## Repository layout

| Folder | Contents |
|---|---|
| [`docs/`](docs/) | One write-up per troubleshooting stage |
| [`configs/linux/`](configs/linux/) | chrony, dnsmasq and ufw configuration for the time/DNS server |
| [`configs/router/`](configs/router/) | Router DHCP and DNS settings, with rollback |

## Redaction note

The organization, device make and model, hostnames, usernames, MAC addresses and real internal addresses are left out. Internal IPs appear as `192.x.x.n` or `10.x.x.n`. Packet captures and logs aren't published because they contain other hosts' traffic.
