#!/bin/bash

set -e

. /etc/os-release 2>/dev/null || true

echo "Installing Anki..."

if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    sudo pacman -S --noconfirm --needed anki
else
    sudo apt install -y anki
fi

echo "Anki installation complete!"
