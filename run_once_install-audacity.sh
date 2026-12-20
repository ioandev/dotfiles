#!/bin/bash

set -e

. /etc/os-release 2>/dev/null || true

echo "Installing Audacity..."

if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    sudo pacman -S --noconfirm --needed audacity
else
    sudo apt install -y audacity
fi

# Audacity's plugin validator deadlocks while scanning the lsp-plugins VST2
# builds in /usr/lib/vst (pulled in with EasyEffects), so the first launch never
# finishes. The chezmoi-managed ~/.local/share/applications/audacity.desktop
# points VST_PATH at ~/.vst instead, which replaces the default VST2 search
# paths. Same plugins are still reachable through LADSPA/LV2.
mkdir -p "$HOME/.vst"

echo "Audacity installation complete!"
