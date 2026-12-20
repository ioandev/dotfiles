#!/bin/bash
#
# 8 GB of compressed swap in RAM (zram), set up at every boot by systemd's zram-generator.
#
# Swapping to compressed RAM is far faster than swapping to disk and needs no partition or swap file. With zstd,
# memory pages typically compress about three to one, so a full 8 GB of swap costs roughly 2.5 to 3 GB of real RAM.
# It gives the kernel somewhere to put cold pages when a big VM and a browser fill the machine, instead of
# freezing or killing things (the machine has no other swap).
#
# Also, as the Arch wiki recommends for swap on zram:
# - the sysctl values tuned for it (swap early to compressed RAM, no readahead);
# - zswap turned off, now and at every boot, so pages aren't compressed twice (Manjaro's kernel enables it).
#
# Safe to run again: it only rewrites the same files and restarts the zram device.

set -e

. /etc/os-release 2>/dev/null || true

echo "Setting up 8 GB of compressed swap (zram)..."

if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    sudo pacman -S --noconfirm --needed zram-generator
else
    sudo apt install -y systemd-zram-generator
fi

sudo tee /etc/systemd/zram-generator.conf > /dev/null <<'EOF'
# Written by chezmoi (run_once_configure-zram-swap.sh): 8 GB of compressed swap in RAM.
[zram0]
zram-size = 8192
compression-algorithm = zstd
swap-priority = 100
fs-type = swap
EOF

sudo tee /etc/sysctl.d/99-vm-zram-parameters.conf > /dev/null <<'EOF'
# Written by chezmoi (run_once_configure-zram-swap.sh): tuned for swap on zram, as the Arch wiki recommends.
vm.swappiness = 180
vm.watermark_boost_factor = 0
vm.watermark_scale_factor = 125
vm.page-cluster = 0
EOF

# zswap compresses pages on their way to a disk swap; with zram it would compress them twice.
sudo tee /etc/tmpfiles.d/disable-zswap.conf > /dev/null <<'EOF'
# Written by chezmoi (run_once_configure-zram-swap.sh): zram does the compressing, so zswap stays off.
w /sys/module/zswap/parameters/enabled - - - - N
EOF
if [ -e /sys/module/zswap/parameters/enabled ]; then
    echo N | sudo tee /sys/module/zswap/parameters/enabled > /dev/null
fi

sudo sysctl --system > /dev/null
sudo systemctl daemon-reload
sudo systemctl restart systemd-zram-setup@zram0.service

swapon --show
echo "Compressed swap ready: zswap $(cat /sys/module/zswap/parameters/enabled 2>/dev/null || echo off), swappiness $(cat /proc/sys/vm/swappiness)."
