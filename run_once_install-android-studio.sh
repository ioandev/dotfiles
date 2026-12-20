#!/bin/bash

set -e

. /etc/os-release 2>/dev/null || true

# Keep in sync with ANDROID_HOME / ANDROID_SDK_ROOT in dot_zshrc.tmpl.
# This is also the path Android Studio's setup wizard defaults to.
SDK_ROOT="$HOME/Android/Sdk"
CMDLINE_TOOLS_FALLBACK="https://dl.google.com/android/repository/commandlinetools-linux-13114758_latest.zip"

read -r -p "Install Android Studio + SDK? (~1.3GB download) [y/N] " response
if [[ ! "$response" =~ ^[Yy]$ ]]; then
    echo "Skipping Android Studio installation."
    exit 0
fi

if [[ -d /opt/android-studio ]]; then
    echo "Android Studio already installed, skipping IDE."
elif [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    echo "Installing Android Studio..."
    yay -S --noconfirm android-studio
else
    echo "Installing Android Studio..."
    sudo apt install -y wget unzip
    wget -O /tmp/android-studio.tar.gz "https://redirector.gvt1.com/edgedl/android/studio/ide-zips/latest/android-studio-latest-linux.tar.gz"
    sudo tar -xzf /tmp/android-studio.tar.gz -C /opt
    rm /tmp/android-studio.tar.gz
    sudo ln -sf /opt/android-studio/bin/studio.sh /usr/local/bin/android-studio
fi

# The IDE ships no SDK — install the command-line tools so $ANDROID_HOME is real
# and adb/sdkmanager work without ever opening the setup wizard.
SDKMANAGER="$SDK_ROOT/cmdline-tools/latest/bin/sdkmanager"
if [[ -x "$SDKMANAGER" ]]; then
    echo "Android SDK command-line tools already present in $SDK_ROOT."
else
    echo "Installing Android SDK command-line tools into $SDK_ROOT..."
    url=$(curl -fsSL https://developer.android.com/studio \
        | grep -oE 'https://dl\.google\.com/android/repository/commandlinetools-linux-[0-9]+_latest\.zip' \
        | head -1) || true
    [[ -n "$url" ]] || url="$CMDLINE_TOOLS_FALLBACK"
    curl -fsSL -o /tmp/android-cmdline-tools.zip "$url"
    rm -rf /tmp/android-cmdline-tools
    unzip -q /tmp/android-cmdline-tools.zip -d /tmp/android-cmdline-tools
    mkdir -p "$SDK_ROOT/cmdline-tools"
    mv /tmp/android-cmdline-tools/cmdline-tools "$SDK_ROOT/cmdline-tools/latest"
    rm -rf /tmp/android-cmdline-tools /tmp/android-cmdline-tools.zip
fi

export ANDROID_HOME="$SDK_ROOT"
export ANDROID_SDK_ROOT="$SDK_ROOT"

# sdkmanager needs a JDK, and this script runs before run_once_install-java21.sh
# (alphabetical order) — fall back to the JBR that ships with Android Studio.
if ! command -v java >/dev/null 2>&1 && [[ -x /opt/android-studio/jbr/bin/java ]]; then
    export JAVA_HOME=/opt/android-studio/jbr
    export PATH="$JAVA_HOME/bin:$PATH"
fi

# Newest *stable* platform and build-tools (the regexes drop previews and rc builds).
packages=$("$SDKMANAGER" --list 2>/dev/null | awk -F'|' 'NF > 1 { gsub(/[[:space:]]/, "", $1); print $1 }') || true
platform=$(printf '%s\n' "$packages" | grep -E '^platforms;android-[0-9]+$' | sort -V | tail -1) || true
buildtools=$(printf '%s\n' "$packages" | grep -E '^build-tools;[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1) || true

yes | "$SDKMANAGER" --licenses >/dev/null
"$SDKMANAGER" --install platform-tools ${platform:+"$platform"} ${buildtools:+"$buildtools"}

echo "Android Studio installation complete!"
echo "SDK at $SDK_ROOT (platform-tools${platform:+, $platform}${buildtools:+, $buildtools})"
echo "Open a new shell to pick up ANDROID_HOME/ANDROID_SDK_ROOT and adb on PATH."
