# Stage 4: DNS redirect capture

[← Stage 3](03-hardware-and-options.md) · [Overview](../README.md) · [Next: time/DNS server build →](05-time-dns-server-build.md)

## Goal

Find out whether the transmitter ever looks up a time server by name. If it does, that lookup can be redirected.

## Lab setup

A spare small-business router already hosted a small isolated segment, separate from the production network. The only other device on it is a Windows host that runs other services, so it had to keep working throughout.

```mermaid
flowchart TB
    ISP(["Upstream ISP link"])
    R["Router<br/>192.x.x.1<br/>DHCP server"]
    W["Windows host<br/>192.x.x.200 (static)<br/>Wireshark · w32tm"]
    T["Clock transmitter<br/>192.x.x.50 (DHCP reservation)"]
    C(["Wall clocks"])
    ISP --- R
    R --- W
    R --- T
    T -. "DNS lookups would go here<br/>(DHCP DNS = capture host)" .-> W
    T -. "RF time broadcast" .-> C
```

## Steps

1. **Check the impact before changing anything.** On the Windows host, `ipconfig /all` showed *DHCP Enabled: No*, so it uses static settings and a DHCP change can't affect it. The router's DHCP page showed no other active leases.
2. **Reserve an address.** I added a DHCP reservation tied to the transmitter's MAC address (192.x.x.50), so it always gets the same IP.
3. **Send its DNS lookups to the capture host.** I set the router's DHCP DNS server to the Windows host. The router's LAN ports act as a switch, so a DNS query sent to any other address would never reach Wireshark. Pointing DNS at the capture host was the only way to see a lookup.
4. **Capture a cold boot.** In Wireshark I used this capture filter:
   ```
   ether host <transmitter-mac> or port 53 or port 123
   ```
   Then I power-cycled the transmitter and recorded for about 57 minutes.
5. **Analyze in Wireshark.** I used this display filter:
   ```
   eth.addr == <transmitter-mac>
   ```
   to show every frame to or from the device, then checked *Statistics → Conversations* and *Protocol Hierarchy* to confirm nothing was missed.
6. **Check for a management interface on this network too:**
   ```powershell
   Test-NetConnection 192.x.x.50 -Port 80   # repeated for 443, 23, 21, 8080
   ```
7. **Measure the device's clock again:**
   ```powershell
   w32tm /stripchart /computer:192.x.x.50 /samples:3 /dataonly
   ```

## Evidence

**Everything the device sent in 57 minutes:** 5 frames, all within the first 78 seconds after power-up.

| Time after start | Frame |
|---|---|
| 76.6 s | DHCP Discover (requests subnet, router, broadcast, DNS) |
| 76.6 s | ARP probe |
| 76.7 s | DHCP Request |
| 77.2 s | ARP probe for its new address |
| 77.6 s | ARP probe for its new address |

After that, nothing for the remaining **55.6 minutes**: no DNS query, no NTP request, and no ARP for the gateway. A device that wanted to reach any server, local or on the internet, would first have to ARP for the gateway, and that broadcast would have shown up in the capture.

**Ports:** 80, 443, 23, 21 and 8080 were all closed. The device answered ping, so it was online the whole time.

**Clock:** the device's clock was about 24 seconds ahead of a synced host, a slow drift you'd expect from a clock that isn't syncing.

## Findings

1. **Within an hour of boot, there's nothing to redirect.** The device took its address and went quiet.
2. **Its clock is free-running.** It's accurate to within seconds, not an hour, which confirms again that the hour comes from the DST rule.
3. **Still open:** a one-hour capture can't rule out a sync that happens on a longer schedule, such as once a day. Answering that needs a capture that runs for days, which a shared Windows host isn't suited to. That led to stage 5.

## Risk call: what I chose not to do

One idea was to remove the transmitter's coin-cell battery to force it to resync. The evidence said no:

- It has no configured time source to resync from. It would most likely restart at a default date and broadcast that date to every clock in the building.
- The battery may also hold its configuration (time zone, DST rule, RF settings). Losing those would leave the unit unrecoverable without the vendor software.

That would trade a seasonal one-hour error for a permanent, building-wide one, so I left the battery in.

## State left behind

The reservation stayed in place. The router's DHCP DNS setting stayed pointed at the Windows host, which only affects the transmitter, since it's the only DHCP client on the segment. Stage 6 replaces that setting.
