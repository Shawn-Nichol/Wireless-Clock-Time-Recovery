# Stage 5: Time/DNS server build

[← Stage 4](04-dns-redirect-capture.md) · [Overview](../README.md) · [Next: 24-hour observation →](06-extended-observation.md)

## Goal

Stage 4 couldn't rule out a sync that happens less often than once an hour. A capture on a shared Windows host can't run for days, so I built a small dedicated Linux server that can sit on the transmitter's segment indefinitely. It logs every DNS lookup the transmitter makes, and if the transmitter ever asks for time, the server can answer it.

```mermaid
flowchart TB
    ISP(["Upstream ISP link<br/>internet NTP + DNS"])
    R["Router<br/>192.x.x.1<br/>DHCP: DNS server → 192.x.x.49"]
    W["Windows host<br/>192.x.x.200 (static, unchanged)"]
    S["Time/DNS server<br/>192.x.x.49 (DHCP reservation)<br/>Ubuntu Server 24.04 LTS<br/>chrony · dnsmasq · ufw"]
    T["Clock transmitter<br/>192.x.x.50 (DHCP reservation)"]
    C(["Wall clocks"])
    ISP --- R
    R --- W
    R --- S
    R --- T
    T -. "DNS lookups (logged)" .-> S
    T -. "NTP, if it ever asks" .-> S
    S -. "upstream NTP + DNS" .-> ISP
    T -. "RF time broadcast" .-> C
```

Every command below was run over SSH on a fresh install.

## Platform choice

| Requirement | Decision |
|---|---|
| Runs unattended, no desktop needed | **Ubuntu Server 24.04 LTS**, standard (not minimized) install |
| Long support window | Free security updates to 2029, 2034 with Ubuntu Pro (ESM) |
| Future EDR and privileged-access agents | 24.04 LTS is on the vendors' supported-platform lists; the newer 26.04 was not yet listed for every agent |
| Remote management | OpenSSH, LAN-only; no internet-facing remote desktop tool |
| Small attack surface | No optional snaps, no desktop environment |

Installer choices: standard server base, OpenSSH server enabled, password auth for now (key-only planned), no featured snaps, Ubuntu Pro skipped.

## 1. Patch and install the time service

```bash
sudo apt update && sudo apt full-upgrade -y
sudo apt install -y chrony
sudo timedatectl set-timezone America/Edmonton
```

Installing chrony replaces systemd-timesyncd. NTP itself always carries UTC; the time zone only affects local logs.

## 2. Serve time to one client only

[`configs/linux/chrony/lan-server.conf`](../configs/linux/chrony/lan-server.conf) goes in `/etc/chrony/conf.d/`:

- `allow 192.x.x.50`: chrony answers NTP only for the transmitter's reserved address.
- `local stratum 10`: if internet sync is lost, keep serving from the local clock at a low-priority stratum rather than going silent.

```bash
sudo systemctl restart chrony
chronyc tracking
chronyc sources -v
```

## 3. Log every DNS lookup

[`configs/linux/dnsmasq/transmitter-watch.conf`](../configs/linux/dnsmasq/transmitter-watch.conf) goes in `/etc/dnsmasq.d/`. dnsmasq forwards lookups upstream and logs each query with its source address. It does no DHCP; the router keeps that role.

```bash
sudo apt install -y dnsmasq
sudo systemctl restart dnsmasq
```

`bind-dynamic` plus `interface=` keeps dnsmasq off `127.0.0.53` (systemd-resolved), so the two don't fight over port 53. It also follows the NIC's address, so the same config works on the build network and the deployment segment.

## 4. Firewall: deny by default

[`configs/linux/ufw/firewall-rules.sh`](../configs/linux/ufw/firewall-rules.sh):

| Port | Allowed from |
|---|---|
| 22/tcp (SSH) | admin segment |
| 53 (DNS) | transmitter only |
| 123/udp (NTP) | transmitter only |

SSH rules are added before `ufw enable` so enabling the firewall over SSH doesn't cut the session.

This gives two independent controls on the time service: chrony's `allow` list and the host firewall. Either one alone would stop another device from using it.

## 5. Address planning

- The server stays on DHCP. The router holds a **reservation** for its wired NIC (192.x.x.49), so it gets a fixed address on the deployment segment and a normal lease anywhere else. No network config changes are needed when it moves.
- Both reservations (.49 server, .50 transmitter) sit outside the router's dynamic pool.
- The router's DHCP DNS setting is changed to the server **only after** the server is plugged in and verified, so the transmitter is never handed a DNS server that isn't there.

## 6. Validation on the build network

| Test | Command | Result |
|---|---|---|
| Server synced to internet time | `chronyc tracking` | Stratum 2, system clock within ~0.6 ms of NTP time |
| Upstream sources healthy | `chronyc sources -v` | 8 sources reachable, one selected (`^*`), others combined (`^+`) |
| Another host can get time | `w32tm /stripchart /computer:<server>` | Steady answers; offset reflected the *client's* ~4 s drift |
| Server logged that client | `sudo chronyc clients` | Client listed, 3 NTP requests, 0 drops |
| DNS forwarding from another host | `nslookup ubuntu.com <server>` | Resolved |
| Lookup was logged | `tail /var/log/dnsmasq.log` | `query[A] ubuntu.com from 10.x.x.54`, forwarded upstream, answers logged |
| Firewall active | `sudo ufw status numbered` | Active, 6 rules; DNS and NTP tests still pass through it |

The `w32tm` result is a useful side finding: an ordinary Windows client was about 4 seconds off true time, while the server was within a millisecond.

## Planned hardening

- Remove the build-network rules from chrony and ufw after deployment.
- Switch SSH to key-only authentication.
- Install the organization's EDR and privileged-access agents once the time setup is proven.
