# Configuration files

[← Back to overview](../README.md)

## Linux: time/DNS server (Ubuntu Server 24.04 LTS)

| File | Installed at | Purpose |
|---|---|---|
| [`linux/chrony/lan-server.conf`](linux/chrony/lan-server.conf) | `/etc/chrony/conf.d/` | Serves NTP to the transmitter only; local-clock fallback at stratum 10 |
| [`linux/dnsmasq/transmitter-watch.conf`](linux/dnsmasq/transmitter-watch.conf) | `/etc/dnsmasq.d/` | DNS forwarder that logs every query and its source; no DHCP |
| [`linux/ufw/firewall-rules.sh`](linux/ufw/firewall-rules.sh) | run once with `sudo` | Default-deny host firewall; DNS and NTP from the transmitter only, SSH from the admin segment |

Build steps and validation: [stage 5](../docs/05-time-dns-server-build.md).

## Router (test segment)

| File | Purpose |
|---|---|
| [`router/dhcp-dns-settings.md`](router/dhcp-dns-settings.md) | DHCP reservations, the DNS setting at each stage, and rollback |

All addresses are redacted (`192.x.x.n`). The firewall script takes real addresses as variables when it runs, so none are stored in the repository.
