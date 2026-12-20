#!/bin/bash

set -e

. /etc/os-release 2>/dev/null || true

echo "Installing Maven..."

if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    sudo pacman -S --noconfirm maven
else
    sudo apt install -y maven
fi

echo "Maven installation complete!"
