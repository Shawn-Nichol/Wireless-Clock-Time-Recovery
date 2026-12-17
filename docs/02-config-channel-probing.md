# Stage 2: Probing for a configuration channel

[← Stage 1](01-device-reconnaissance.md) · [Overview](../README.md) · [Next: hardware and options →](03-hardware-and-options.md)

## Goal

The vendor's software used to find transmitters on the network and configure them. If I could get a response from the configuration protocol, or find a writable setting over NTP, the time-zone rule might be fixable without the software.

## Steps

### 1. NTP control queries

Some NTP implementations expose their settings through control queries (mode 6). I tried reading them with `ntpq`:

```
ntpq -c "rv 0" 10.x.x.123
ntpq -c rv 10.x.x.123
```

The device only answers ordinary time requests. It exposes no readable or writable variables, and no time-zone setting.

### 2. UDP probes to the proprietary ports

Device discovery is usually done by broadcast, and nmap only sends unicast probes. I sent a set of simple payloads (empty, null bytes, `0xFF`, a standard NTP client request, plain-text strings like `DISCOVER`) to the three proprietary ports and to port 123:

- to the device's own address (unicast)
- to the subnet broadcast address and `255.255.255.255`

Wireshark ran at the same time with a capture filter on the device's MAC, so any reply would be caught, including one sent by broadcast.

**Result:** the three proprietary ports never replied to anything. Without a capture of the real software talking to a transmitter, there's no way to learn that protocol, and blind guessing isn't a realistic plan.

### 3. A side finding in the NTP replies

Port 123 answered every probe, including ones that weren't valid NTP. In Wireshark, the **Origin Timestamp** field of those replies contained readable ASCII (fragments like `local` and `50:1900`) instead of a timestamp.

The device copies a fixed range of the incoming request into its reply. When the request is shorter than a real NTP packet, it reads past the end of my data into leftover buffer memory and sends that back. This is a small **uninitialized-memory disclosure**: it leaks a few stale bytes per reply. It can't be steered and it doesn't write anything, so it doesn't help fix the clock, but it's a real flaw in the device's network stack.

The reference timestamp in those replies decoded to correct UTC again, which agrees with stage 1.

## Findings

1. No configuration channel answers over Ethernet, by unicast or broadcast.
2. NTP only serves time. It doesn't accept or expose the DST setting.
3. The network-only route to changing the setting is closed.
