#!/bin/bash

# Power profiles (power saver / balanced / performance) for a laptop. Noctalia's
# power menu switches them over D-Bus (org.freedesktop.UPower.PowerProfiles).
set -e

. /etc/os-release 2>/dev/null || true

echo "Installing power-profiles-daemon..."

if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    # tlp does the same job its own way and the two fight over the settings.
    if pacman -Qq tlp >/dev/null 2>&1; then
        sudo systemctl disable --now tlp.service || true
        sudo pacman -R --noconfirm tlp || true
    fi
    sudo pacman -S --noconfirm --needed power-profiles-daemon
else
    sudo apt install -y power-profiles-daemon
fi

sudo systemctl enable --now power-profiles-daemon.service

echo "power-profiles-daemon installation complete!"
