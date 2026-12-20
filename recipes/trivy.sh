#!/bin/bash

set -e

. /etc/os-release 2>/dev/null || true

echo "Installing Trivy..."

if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    sudo pacman -S --noconfirm trivy
else
    sudo apt install -y wget gnupg
    wget -qO- https://aquasecurity.github.io/trivy-repo/deb/public.key |
        sudo gpg --dearmor -o /usr/share/keyrings/trivy.gpg
    echo "deb [signed-by=/usr/share/keyrings/trivy.gpg] https://aquasecurity.github.io/trivy-repo/deb generic main" |
        sudo tee /etc/apt/sources.list.d/trivy.list
    sudo apt update
    sudo apt install -y trivy
fi

echo "Trivy installation complete!"
