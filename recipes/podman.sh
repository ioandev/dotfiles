#!/bin/bash

set -e

. /etc/os-release 2>/dev/null || true

echo "Installing Podman and Podman Compose..."

# qemu-user-static + its binfmt rules let podman run/build foreign-arch images
# (e.g. --platform linux/arm64) transparently on x86_64.
if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    sudo pacman -S --noconfirm --needed podman podman-compose qemu-user-static qemu-user-static-binfmt
    # binfmt_misc handlers are only registered when systemd-binfmt re-reads its rules.
    sudo systemctl restart systemd-binfmt
else
    sudo apt install -y podman podman-compose qemu-user-static binfmt-support
fi

echo "Podman installation complete!"
if ls /proc/sys/fs/binfmt_misc/qemu-aarch64 >/dev/null 2>&1; then
    echo "Foreign-arch emulation registered (try: podman run --rm --platform linux/arm64 alpine uname -m)."
else
    echo "Warning: no qemu binfmt handlers registered — check 'systemctl status systemd-binfmt'." >&2
fi
