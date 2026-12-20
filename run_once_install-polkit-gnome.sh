#!/bin/bash

set -e

. /etc/os-release 2>/dev/null || true

# Polkit authentication agent for the niri session (spawned from
# ~/.config/niri/config.kdl). Without a running agent, any action that needs
# a password - e.g. ejecting the fstab-mounted /videos drive from Dolphin -
# fails with "The PolicyKit authentication system appears to be not available".

echo "Installing polkit-gnome..."

if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    sudo pacman -S --noconfirm --needed polkit-gnome
else
    sudo apt install -y policykit-1-gnome
fi

echo "polkit-gnome installation complete!"
