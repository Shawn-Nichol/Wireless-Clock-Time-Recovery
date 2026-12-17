# Stage 6: 24-hour observation

[← Stage 5](05-time-dns-server-build.md) · [Overview](../README.md)

## Goal

Answer the question stage 4 left open: does the transmitter ever ask the network for time on a longer schedule, such as once a day?

## Plan

1. Connect the stage 5 server to the transmitter's segment. It gets 192.x.x.49 from its DHCP reservation.
2. From the Windows host, confirm SSH works, the server is synced (`chronyc sources`), and DNS forwarding works (`nslookup <name> 192.x.x.49`).
3. **Only after step 2 passes,** change the router's DHCP DNS server to 192.x.x.49, leaving the second DNS server empty, so the device can't skip the logging server.
4. Power-cycle the transmitter so it takes a new lease with the new DNS server, and watch its boot live:
   ```bash
   sudo tail -f /var/log/dnsmasq.log | grep 192.x.x.50
   ```
5. Leave it running for 24 hours, then review the DNS log and `sudo chronyc clients`.

## Decision point

| Result | Next step |
|---|---|
| Device looks up a time server by name | Answer that name with the server, and serve corrected time to the transmitter only |
| Device sends NTP to a fixed IP | Look at redirecting that IP at the router |
| No requests at all | The device only keeps time from its own battery-backed clock. Accept the seasonal offset until the vendor software or a replacement is available. |

## Rollback

Set the router's DHCP DNS back to its previous value. The Windows host uses static settings and isn't affected either way.

## Results

*To be added after the observation window.*
