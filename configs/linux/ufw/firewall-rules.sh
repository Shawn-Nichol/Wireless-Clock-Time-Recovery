#!/usr/bin/env bash
# Host firewall for the time/DNS server (ufw).
# Default policy: deny all inbound, allow outbound.
#
#   TRANSMITTER  - the only device that may use DNS and NTP
#   MGMT_NET     - segment the admin host connects from for SSH
#   BUILD_NET    - network used while building and testing; remove after deployment
set -euo pipefail

# Real addresses are passed in at run time and are not stored in the repo:
#   sudo TRANSMITTER=<ip> MGMT_NET=<cidr> BUILD_NET=<cidr> ./firewall-rules.sh
TRANSMITTER="${TRANSMITTER:?set TRANSMITTER to the transmitter IP}"
MGMT_NET="${MGMT_NET:?set MGMT_NET to the admin segment CIDR}"
BUILD_NET="${BUILD_NET:?set BUILD_NET to the build network CIDR}"

# SSH rules first, so enabling the firewall over SSH doesn't cut the session.
ufw allow from "$BUILD_NET" to any port 22 proto tcp
ufw allow from "$MGMT_NET"  to any port 22 proto tcp

# DNS (logging forwarder) and NTP: transmitter only.
ufw allow from "$BUILD_NET"   to any port 53
ufw allow from "$TRANSMITTER" to any port 53
ufw allow from "$BUILD_NET"   to any port 123 proto udp
ufw allow from "$TRANSMITTER" to any port 123 proto udp

ufw --force enable
ufw status numbered

# After deployment, remove the build-network rules (highest number first,
# because ufw renumbers after each delete):
#   ufw delete 5; ufw delete 3; ufw delete 1
