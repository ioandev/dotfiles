#!/bin/bash

set -e

. /etc/os-release 2>/dev/null || true

echo "Installing Ventoy..."

if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    # In [extra]; provides ventoy, ventoygui and ventoyweb. xorg-xhost lets the
    # ~/.local/bin/ventoygui wrapper give the root GUI access to Xwayland.
    sudo pacman -S --noconfirm --needed ventoy xorg-xhost
else
    sudo apt install -y x11-xserver-utils  # xhost, for the ventoygui wrapper

    # No apt package upstream: install the latest release tarball into /opt/ventoy.
    # Its scripts must run from their own directory, hence the cd wrappers below.
    VENTOY_VERSION=$(curl -s https://api.github.com/repos/ventoy/Ventoy/releases/latest | grep -oP '"tag_name": "v\K(.*)(?=")')
    TARBALL="ventoy-${VENTOY_VERSION}-linux.tar.gz"
    BASE_URL="https://github.com/ventoy/Ventoy/releases/download/v${VENTOY_VERSION}"
    TMP_DIR=$(mktemp -d)
    trap 'rm -rf "$TMP_DIR"' EXIT

    wget -O "$TMP_DIR/$TARBALL" "$BASE_URL/$TARBALL"
    wget -O "$TMP_DIR/sha256.txt" "$BASE_URL/sha256.txt"
    (cd "$TMP_DIR" && grep " ${TARBALL}\$" sha256.txt | sha256sum -c -)

    sudo rm -rf /opt/ventoy
    sudo mkdir -p /opt/ventoy
    sudo tar -xzf "$TMP_DIR/$TARBALL" -C /opt/ventoy --strip-components=1

    for pair in ventoy:Ventoy2Disk.sh ventoyweb:VentoyWeb.sh ventoygui:VentoyGUI.x86_64; do
        name=${pair%%:*}
        target=${pair#*:}
        printf '#!/bin/sh\ncd /opt/ventoy && exec ./%s "$@"\n' "$target" | sudo tee "/usr/local/bin/$name" >/dev/null
        sudo chmod 755 "/usr/local/bin/$name"
    done
fi

echo "Ventoy installation complete!"
echo "Usage: sudo ventoy -i /dev/sdX (wipes the drive), or run ventoygui."
