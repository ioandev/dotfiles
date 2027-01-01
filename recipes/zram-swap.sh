#!/bin/bash
#
# Compressed swap in RAM (zram), set up at every boot by systemd's zram-generator. The size
# is per machine, in .chezmoidata/swap.yaml.
#
# Swapping to compressed RAM is far faster than swapping to disk and needs no partition or swap file. It gives
# the kernel somewhere to put cold pages when a big VM and a browser fill the machine, instead of freezing or
# killing things.
#
# Also, as the Arch wiki recommends for swap on zram:
# - the sysctl values tuned for it (swap early to compressed RAM, no readahead);
# - zswap turned off, now and at every boot, so pages aren't compressed twice (Manjaro's kernel enables it).
#
# Safe to run again, also on a busy machine: resizing means emptying the swap into memory first, so that is only
# done when it fits. When it does not, a bigger size comes as a second device until the next start.

set -e

. /etc/os-release 2>/dev/null || true

# machine-setup passes the size; by hand, ask chezmoi.
SWAP_GB="${SWAP_GB:-$(chezmoi execute-template '{{ index .swap_gb .profile }}')}"
[[ "$SWAP_GB" =~ ^[1-9][0-9]*$ ]] || { echo "No swap size for this profile in .chezmoidata/swap.yaml (got '$SWAP_GB')." >&2; exit 1; }

echo "Setting up $SWAP_GB GB of compressed swap (zram)..."

if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    sudo pacman -S --noconfirm --needed zram-generator
else
    sudo apt install -y systemd-zram-generator
fi

sudo tee /etc/systemd/zram-generator.conf > /dev/null <<EOF
# Written by chezmoi (recipes/zram-swap.sh); the size is in .chezmoidata/swap.yaml.
[zram0]
zram-size = $((SWAP_GB * 1024))
compression-algorithm = zstd
swap-priority = 100
fs-type = swap
EOF

sudo tee /etc/sysctl.d/99-vm-zram-parameters.conf > /dev/null <<'EOF'
# Written by chezmoi (recipes/zram-swap.sh): tuned for swap on zram, as the Arch wiki recommends.
vm.swappiness = 180
vm.watermark_boost_factor = 0
vm.watermark_scale_factor = 125
vm.page-cluster = 0
EOF

# zswap compresses pages on their way to a disk swap; with zram it would compress them twice.
sudo tee /etc/tmpfiles.d/disable-zswap.conf > /dev/null <<'EOF'
# Written by chezmoi (recipes/zram-swap.sh): zram does the compressing, so zswap stays off.
w /sys/module/zswap/parameters/enabled - - - - N
EOF
if [ -e /sys/module/zswap/parameters/enabled ]; then
    echo N | sudo tee /sys/module/zswap/parameters/enabled > /dev/null
fi

sudo sysctl --system > /dev/null
sudo systemctl daemon-reload

# ---------------------------------------------------------------- the size, now

want=$((SWAP_GB * 1024 * 1024))                                          # all in KiB
have=$(awk '$1 ~ /^\/dev\/zram/ {s += $3} END {print s + 0}' /proc/swaps)
used=$(awk '$1 ~ /^\/dev\/zram/ {s += $4} END {print s + 0}' /proc/swaps)
free=$(awk '$1 == "MemAvailable:" {print $2}' /proc/meminfo)
spare=$(awk '$1 == "MemTotal:" {m = $2 / 10; print int(m > 1048576 ? m : 1048576)}' /proc/meminfo)
gb() { awk -v k="$1" 'BEGIN {printf "%.1f GB", k / 1048576}'; }

if (( have > want - 1024 && have <= want )); then
    echo "Already $SWAP_GB GB."
elif (( free > used + spare )); then
    # What is in the swap fits in memory, with a tenth of it (at least 1 GB) to spare: make it anew.
    while read -r dev; do
        [[ "$dev" == /dev/zram0 ]] && continue
        sudo swapoff "$dev"                                              # a second device from below
        sudo udevadm settle
        sudo zramctl --reset "$dev" || true                              # left empty it costs nothing
    done < <(awk '$1 ~ /^\/dev\/zram/ {print $1}' /proc/swaps)
    sudo systemctl stop dev-zram0.swap
    sudo systemctl restart systemd-zram-setup@zram0.service
    sudo systemctl start dev-zram0.swap
elif (( want - have >= 1048576 )); then
    echo "$(gb "$used") is in the swap and only $(gb "$free") of memory is free: too tight to empty it, so it stays."
    echo "Adding $(gb $((want - have))) next to it; from the next start it is one of $SWAP_GB GB."
    dev=$(sudo zramctl --find --size $((want - have))KiB --algorithm zstd)
    sudo mkswap "$dev" > /dev/null
    sudo swapon --priority 100 "$dev"
else
    echo "$(gb "$used") is in the swap and only $(gb "$free") of memory is free: too tight, so it stays $(gb "$have") for now."
    echo "From the next start it is $SWAP_GB GB."
fi

swapon --show
echo "Compressed swap ready: zswap $(cat /sys/module/zswap/parameters/enabled 2>/dev/null || echo off), swappiness $(cat /proc/sys/vm/swappiness)."
