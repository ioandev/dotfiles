#!/bin/bash

set -e

. /etc/os-release 2>/dev/null || true

# vainfo, from libva-utils.
#
# Why this matters beyond diagnostics: the energixer worker's capability probe
# (apps/worker/src/capabilities.ts, detectVendor) shells out to `vainfo` and
# greps for VAEntrypointEncSlice to decide whether a VAAPI GPU exists. With
# vainfo missing the call throws, detection falls through to vendor "none", and
# the worker silently software-encodes on libx264 + libsvtav1 — even though
# VAAPI encode works fine on this box.
#
# On this VM /dev/dri/renderD128 is a virtio-gpu that proxies VA-API through to
# the host's Radeon RX 7800 XT (virtio_gpu_drv_video.so). Measured on a
# grain-heavy 1080p clip, the 4-rendition ladder: 10.98 s software vs 4.51 s on
# VAAPI — 2.4x, for the cost of this package.
#
# The worker's own container already installs libva-utils for exactly this
# reason; `just dev` runs the worker on the host, which is why the host needs
# it too.

echo "Installing libva-utils (vainfo)..."

if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    sudo pacman -S --noconfirm --needed libva-utils
else
    sudo apt install -y vainfo
fi

echo ""
echo "VA-API entrypoints now visible to the worker probe:"
# Encode entrypoints are the ones detectVendor keys on. Never fail the script
# on this — a host with no GPU is a supported state, not a broken install.
vainfo 2>/dev/null | grep -E 'Driver version|VAEntrypointEncSlice' || \
    echo "  (none — this host will software-encode, which is supported)"

echo ""
echo "libva-utils installation complete!"
