#!/bin/bash

set -e

. /etc/os-release 2>/dev/null || true

echo "Installing android-file-transfer (MTP mount for the phone)..."

# Provides aft-mtp-mount, the FUSE backend behind ~/.local/bin/mount-s22. gvfs-mtp
# alone is not enough: it only serves mtp:// URIs to GIO apps, which leaves
# FreeFileSync (and anything else using plain POSIX paths) unable to see the phone.
if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    sudo pacman -S --noconfirm --needed android-file-transfer
else
    sudo apt install -y android-file-transfer
fi

echo "android-file-transfer installation complete!"
echo "Mount the phone with: mount-s22"
