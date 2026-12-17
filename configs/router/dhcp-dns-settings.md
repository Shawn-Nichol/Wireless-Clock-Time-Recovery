# Router configuration (test segment)

The router has no readable text config export, so its relevant settings are recorded here. Only the DHCP and DNS settings were changed during this project. Nothing else on the router was touched.

Location in the web UI: **Setup → DHCP**

## DHCP server

| Setting | Value | Changed? |
|---|---|---|
| DHCP server | Enabled | No |
| Client lease time | 1440 minutes (24 h) | No |
| Dynamic IP range | 192.x.x.100 – 192.x.x.149 | No |

![Router DHCP settings: dynamic range and static entries (redacted)](images/dhcp-reservations.png)

*Setup → DHCP after stage 5 prep: both reservations in place. MAC addresses, device names and internal octets redacted.*

## Static entries (DHCP reservations)

| IP address | Device | MAC | Added in |
|---|---|---|---|
| 192.x.x.49 | Time/DNS server (wired NIC) | `xx:xx:xx:xx:xx:xx` | Stage 5 |
| 192.x.x.50 | Clock transmitter | `xx:xx:xx:xx:xx:xx` | Stage 4 |

Both reservations sit **outside** the dynamic range, so the router can never give either address to another device.

## DNS handed out by DHCP

| Field | Stage 4 | Stage 6 | Why |
|---|---|---|---|
| DNS Server 1 | 192.x.x.200 (Windows capture host) | 192.x.x.49 (time/DNS server) | Sends the transmitter's lookups to the host that records them |
| DNS Server 2 | 0.0.0.0 (empty) | 0.0.0.0 (empty) | Left empty on purpose, so the device can't bypass the logging server |

![Router DNS handed out by DHCP (redacted)](images/dhcp-dns.png)

*DNS settings after stage 4: DNS Server 1 still points at the Windows capture host, DNS Server 2 empty, DNS Local Database unused. Stage 6 changes DNS Server 1 to the time/DNS server.*

**Who this affects:** only DHCP clients on this segment, which are the transmitter and the time/DNS server. The Windows host uses static IP and DNS settings, which was checked before every change.

**Order of change in stage 6:** the server is connected and verified *first* (SSH, upstream sync, DNS forwarding), and DNS Server 1 is changed *after*. This way the transmitter is never handed a DNS server that isn't running yet.

## Not used

| Feature | Status | Note |
|---|---|---|
| DNS Local Database | Empty | The router could override hostnames itself, but clients don't use the router for DNS. Any redirect is done on the time/DNS server instead, where it's logged. |
| WINS server | 0.0.0.0 | Not needed |

## Rollback

1. Setup → DHCP → set **DNS Server 1** back to the previous value in the table above.
2. Save settings.
3. Power-cycle the transmitter so it takes a new lease.

Leave the reservations in place. They're harmless and useful for any later test.
