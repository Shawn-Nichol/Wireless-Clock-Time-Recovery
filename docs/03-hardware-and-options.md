# Stage 3: Hardware inspection and options

[← Stage 2](02-config-channel-probing.md) · [Overview](../README.md) · [Next: DNS redirect capture →](04-dns-redirect-capture.md)

## Goal

With the network route closed, check whether the hardware offers another way in, and compare the remaining options honestly.

## What I found inside

I opened the case. The main chip is an ARM Cortex-M3 microcontroller with Ethernet built in, so the custom network stack runs on the same chip as everything else. Next to it is a populated 2×5 pin header, a standard JTAG/SWD debug connector.

## Options considered

| Option | Cost | Risk | Decision |
|---|---|---|---|
| Debug header (JTAG/SWD): read firmware, find the setting | Debug probe plus a lot of time | High: one wrong write can brick the only working unit | **Not pursued** |
| Used transmitter bundled with the old software | About $125 | Unknown condition and compatibility | Not pursued |
| Vendor software on its own | About $860 | Low | Not in budget |
| New transmitter | About $2,000 | Low | Not in budget |
| Change the production DNS server | Free | Affects every system on the main network | **Ruled out** |
| Redirect only the transmitter's time lookups on an isolated segment | Free, using an existing spare router | Low, contained to one segment | **Chosen: stages 4 to 6** |

## Why the redirect

The vendor setting can't be reached, but the device may still be getting its time from somewhere. If it looks up a time server by name, I can answer that lookup on a segment I control and send it time that's been shifted to cancel out the wrong DST rule. The device's configuration never changes, and nothing outside that segment is touched.

Before building anything, I needed to know whether the device makes those lookups at all. That's stage 4.
