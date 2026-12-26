#!/bin/bash

# .NET SDKs 8, 9, 10 and 11 side by side, from Microsoft's own installer
# (https://dot.net/v1/dotnet-install.sh) into /usr/share/dotnet.
#
# Why not the distro packages (the dotnet-sdk recipe): the Manjaro repos stop at
# 10, and their `dotnet` launcher cannot start an SDK newer than itself. A
# machine that needs 11 next to the older ones gets all of them from here
# instead. The two do not mix: this recipe refuses where the distro's dotnet is
# installed.
#
# Re-running is safe: versions that are already there are skipped, and each
# channel moves up to its newest patch release.
set -e

CHANNELS=(8.0 9.0 10.0 11.0)     # oldest first: the launcher of the newest one must be written last
ROOT=/usr/share/dotnet

. /etc/os-release 2>/dev/null || true

if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    if pacman -Qq dotnet-host >/dev/null 2>&1; then
        echo "The distro's dotnet packages are installed (dotnet-host). This recipe installs" >&2
        echo "Microsoft's builds into the same folder and must not run next to them." >&2
        echo "Remove them (sudo pacman -Rns dotnet-host and what depends on it) or drop this recipe." >&2
        exit 1
    fi
    echo "Installing what the .NET runtime needs..."
    sudo pacman -S --noconfirm --needed icu krb5 libunwind zlib openssl ca-certificates curl
else
    if dpkg -s dotnet-host >/dev/null 2>&1; then
        echo "The distro's dotnet packages are installed (dotnet-host); not mixing with them." >&2
        exit 1
    fi
    sudo apt install -y libicu-dev libssl-dev zlib1g ca-certificates curl
fi

installer=$(mktemp)
trap 'rm -f "$installer"' EXIT
curl -fsSL --retry 3 https://dot.net/v1/dotnet-install.sh -o "$installer"

for channel in "${CHANNELS[@]}"; do
    echo ""
    echo "Installing the .NET $channel SDK..."
    if ! sudo bash "$installer" --channel "$channel" --install-dir "$ROOT" --no-path; then
        # A version that is not released yet only exists as a preview.
        echo "No released .NET $channel SDK; trying its newest preview..."
        sudo bash "$installer" --channel "$channel" --quality preview --install-dir "$ROOT" --no-path
    fi
done

# On the PATH of every user and every program, shells or not.
sudo ln -sfn "$ROOT/dotnet" /usr/local/bin/dotnet
# Where a built program (bin/Debug/.../MyApp) looks for the runtime.
sudo mkdir -p /etc/dotnet
echo "$ROOT" | sudo tee /etc/dotnet/install_location >/dev/null

sudo tee /etc/profile.d/dotnet.sh >/dev/null <<EOF
# Written by the dotnet-install-sdks recipe of the dotfiles.
export DOTNET_ROOT=$ROOT
export DOTNET_CLI_TELEMETRY_OPTOUT=1
export DOTNET_NOLOGO=1
case ":\$PATH:" in *":\$HOME/.dotnet/tools:"*) ;; *) export PATH="\$PATH:\$HOME/.dotnet/tools" ;; esac
EOF

echo ""
echo "Installed SDKs:"
/usr/local/bin/dotnet --list-sdks

missing=0
for channel in "${CHANNELS[@]}"; do
    /usr/local/bin/dotnet --list-sdks | grep -q "^${channel%.*}\.[0-9]" || { echo "The .NET $channel SDK is missing." >&2; missing=1; }
done
[[ $missing == 0 ]] || exit 1

echo ".NET SDK installation complete!"
