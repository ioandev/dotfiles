#!/bin/bash

# firewall: drop unsolicited inbound traffic (LAN + public IPv6), allow everything outbound.
# Re-running is safe: existing rules are skipped, rules added by hand are kept (no reset).
set -e

. /etc/os-release 2>/dev/null || true

echo "Installing ufw..."

if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    sudo pacman -S --noconfirm --needed ufw
else
    sudo apt install -y ufw
fi

echo "Configuring ufw..."

sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw default deny routed

# Tailscale: own devices on the tailnet can reach local services; UDP 41641 lets
# peers connect directly instead of via DERP relays.
sudo ufw allow in on tailscale0 comment 'tailscale: tailnet devices'
sudo ufw allow 41641/udp comment 'tailscale: direct connections'

# libvirt system NAT network (qemu:///system "default"): guests need DHCP/DNS from
# the host and forwarding out. Harmless while virbr0 doesn't exist.
sudo ufw allow in on virbr0 comment 'libvirt: guest DHCP/DNS'
sudo ufw route allow in on virbr0 comment 'libvirt: guest outbound'
sudo ufw route allow out on virbr0 comment 'libvirt: guest return traffic'

# ICMP, DHCP, DHCPv6 and mDNS (avahi/printer discovery) are allowed by ufw's built-in before.rules.

sudo systemctl enable --now ufw
sudo ufw --force enable

sudo ufw status verbose

echo "ufw installation complete!"
echo ""
echo "NOTE: open a port to the LAN with e.g. 'sudo ufw allow from 192.168.1.0/24 to any port 3000 proto tcp'."
