#!/bin/bash

set -e

. /etc/os-release 2>/dev/null || true

echo "Installing FreeFileSync..."

if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    # -bin over the source package: the non-bin AUR build compiles against wxWidgets
    # and takes minutes for the same upstream binary.
    yay -S --noconfirm --needed freefilesync-bin
else
    # No apt package upstream, and the official tarball URL is version-pinned behind
    # the download page, so there is nothing stable to wget here.
    echo "FreeFileSync: no Debian package upstream. Grab the Linux tarball from"
    echo "https://freefilesync.org/download.php and extract it to /opt."
    exit 1
fi

echo "FreeFileSync installation complete!"
