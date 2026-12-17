# Stage 1: Device reconnaissance

[← Back to overview](../README.md) · [Next: probing for a config channel →](02-config-channel-probing.md)

## Goal

Learn what the transmitter does on a network, what it exposes, and whether its clock is actually wrong or just being displayed wrong.

## Setup

I moved the transmitter off the production network onto an isolated bench network, with a Windows laptop running Wireshark and nmap. Testing away from production meant nothing I did could affect other systems.

```mermaid
flowchart TB
    R["Bench router<br/>DHCP server"]
    L["Windows laptop<br/>Wireshark · nmap"]
    T["Clock transmitter<br/>10.x.x.123 (DHCP)"]
    C(["Wall clocks"])
    R --- L
    R --- T
    T -. "RF time broadcast" .-> C
```

## Steps

### 1. Capture the boot

In Wireshark I set a capture filter on the transmitter's MAC address before powering it on, so the capture contained only its traffic:

```
ether host <transmitter-mac>
```

Then I power-cycled it.

**What I saw:** a DHCP Discover and Request, then ARP checks for its new address. Opening the DHCP packets in Wireshark (*Dynamic Host Configuration Protocol → Options*) showed:

- **Option 55, Parameter Request List:** subnet mask, router, broadcast address and DNS server. Nothing else.
- **No option 12 (host name) and no option 60 (vendor class).**
- **No option 42 (NTP servers)**, so DHCP can't hand it a time server.

The minimal request list points to a custom embedded network stack, not an off-the-shelf module with documented configuration.

### 2. Scan for services

From an elevated prompt:

```
nmap -sS -sU -p- -sV -T4 10.x.x.123
```

| Result | Meaning |
|---|---|
| All TCP ports closed | No web page, Telnet, FTP or SSH to configure it through |
| 123/udp open, answers as an NTP server | The device serves time |
| Three high-numbered UDP ports `open\|filtered` | Likely the vendor's proprietary configuration protocol |

While nmap ran, Wireshark showed its service-detection probes (DTLS, portmap, malformed NTP) hitting those three ports. None of them got a reply. Only port 123 ever answered.

### 3. Check the device's clock

I asked the device for the time over NTP, using the `ntp-info` nmap script and Windows:

```
nmap -sU -p 123 --script ntp-info 10.x.x.123
w32tm /stripchart /computer:10.x.x.123 /samples:3 /dataonly
```

The device reported **16:11 UTC**, which was exactly right (10:11 local Alberta time).

## Findings

1. **The device's clock isn't wrong.** It keeps accurate UTC. The one-hour error happens when it converts UTC to local time using the old Mountain daylight-saving rule (UTC−7 in winter) instead of the new permanent UTC−6.
2. **The DST rule is a vendor setting**, not something NTP carries. Serving it correct time won't change how it converts that time.
3. **The only ways in are NTP and three proprietary ports.** There's no management interface on any standard port.

Next question: can either of those ports be used to change the setting?
