#!/bin/bash

set -e

. /etc/os-release 2>/dev/null || true

# vlc-git (VLC 4 nightly, see INVESTIGATION.md) is held back in
# run_once_before_00-system-update.sh, so nothing rebuilds it when the libraries it
# links against change. The qt6-base/qt6-declarative 6.11.1 -> 6.11.2 upgrade
# (2026-09-13) broke it: the Qt interface's ahead-of-time-compiled QML no longer
# loads, so VLC plays in the background with no window ("unable to create main
# interface" in the journal). The ffmpeg 9 soname bump (libavcodec.so.62 -> .63),
# protobuf 36, x265 4.3 and libbluray 1.5 also knocked out the avcodec, vaapi,
# chromecast, x265 and bluray plugins.
#
# chezmoi re-runs a run_once script whenever its contents change, so after the next
# Qt or ffmpeg upgrade breaks VLC, update the line below and apply again.
# Last rebuild: qt6 6.11.2, ffmpeg 9.0.1 (2026-11-01)

if [[ "$ID" != "manjaro" ]] && [[ "$ID_LIKE" != *"arch"* ]]; then
    exit 0
fi

if ! pacman -Q vlc-git &>/dev/null; then
    echo "vlc-git not installed, skipping rebuild."
    exit 0
fi

echo "Rebuilding vlc-git against the current Qt and ffmpeg..."

# vlc-plugin-lua-git is a split package of the same PKGBUILD. It replaces the stock
# vlc-plugin-lua 3.x, whose liblua_plugin.so fails to load under VLC 4 (undefined
# symbol: playlist_VolumeGet). Left interactive like the paru call in the system
# update: pacman asks before removing the conflicting vlc-plugin-lua.
paru -S --rebuild vlc-git vlc-plugin-lua-git

echo "vlc-git rebuild complete!"
