#!/bin/bash
# Bidirectional clipboard bridge for a Wayland (niri) VM guest with SPICE.
# vdagent syncs host <-> X11 (xwayland-satellite display); satellite itself never
# syncs selections without a focused X window, so this bridges X11 <-> Wayland.
#
# TEXT: content comparison on both sides prevents an infinite ping-pong loop, and
# empty selections are never propagated: apps (zellij, VSCode, ...) clear-then-set
# the clipboard on copy, and mirroring that transient empty lets it race back across
# the bridge (~40ms round-trip) and clobber the value you just copied -> the copy
# "vanishes" until you copy again. Dropping empties breaks that feedback loop.
#
# IMAGES go both ways. Screenshots (niri `Print`, `grim | wl-copy`, swappy) land ONLY
# on the Wayland clipboard, and host images (via vdagent) land ONLY on X11. Readers
# pick one side: xclip tools read X11, and Claude Code (since ~2.1.33x) asks
# `wl-paste --list-types` FIRST under Wayland and gives up if it lists no image --
# it no longer falls back to X11, so host images must reach Wayland too.
# Loop guard = md5 of the image bytes on both sides, same idea as the text compare:
# a mirrored image hashes equal on the way back, so it stops after one hop.
# x_to_wayland gates on the X11 TARGETS list, never on read emptiness: an xclip image
# owner hands back its raw bytes even for a UTF8_STRING request. If X11 offers both
# text and an image, text wins (same order as wayland_to_x; wl-copy offers one type).
#
# HANGS: every clipboard READ is wrapped in `timeout`. A selection owner that never
# answers (vdagent mid-transfer from the host, a dead app) makes `xclip -o` block
# forever -- that froze the x_to_wayland loop for 1.5 days (host->VM copies stopped
# reaching Wayland apps until the bridge was restarted).
#
# Requires: wl-clipboard, xclip, clipnotify, coreutils timeout. Spawned by niri (guest profile only).

wayland_to_x() {
    # Fires on every Wayland clipboard change; re-reads the current content by type.
    wl-paste --watch sh -c '
        types=$(timeout 2 wl-paste --list-types 2>/dev/null)
        case "$types" in
            *text/plain*)
                new=$(timeout 2 wl-paste --no-newline --type text/plain 2>/dev/null)
                [ -z "$new" ] && exit 0   # ignore transient empty (see header)
                cur=$(timeout 2 xclip -o -selection clipboard -t UTF8_STRING 2>/dev/null)
                [ "$new" != "$cur" ] && printf %s "$new" | xclip -i -selection clipboard
                ;;
            *image/png*)
                # Mirror the image to X11 for xclip-based readers; skip if X11 already
                # holds the same bytes (the loop guard -- see header).
                tmp=$(mktemp) || exit 0
                timeout 5 wl-paste --type image/png > "$tmp" 2>/dev/null
                if [ -s "$tmp" ]; then
                    cur=$(timeout 5 xclip -o -selection clipboard -t image/png 2>/dev/null | md5sum)
                    [ "$(md5sum < "$tmp")" != "$cur" ] && xclip -i -selection clipboard -t image/png "$tmp"
                fi
                rm -f "$tmp"
                ;;
        esac
    '
}

x_to_wayland() {
    # Gate on the TARGETS list, not on read emptiness (see header).
    while clipnotify -s clipboard; do
        targets=$(timeout 2 xclip -o -selection clipboard -t TARGETS 2>/dev/null)
        case "$targets" in
            *UTF8_STRING*|*STRING*)
                new=$(timeout 2 xclip -o -selection clipboard -t UTF8_STRING 2>/dev/null)
                [ -z "$new" ] && continue   # ignore transient empty (see header)
                cur=$(timeout 2 wl-paste --no-newline --type text/plain 2>/dev/null)
                [ "$new" != "$cur" ] && printf %s "$new" | wl-copy
                ;;
            *image/*)
                # Host images arrive here via vdagent. Prefer png, else the first image type.
                ty=image/png
                case "$targets" in
                    *image/png*) ;;
                    *) ty=$(printf '%s\n' "$targets" | grep -m1 '^image/') ;;
                esac
                tmp=$(mktemp) || continue
                timeout 5 xclip -o -selection clipboard -t "$ty" > "$tmp" 2>/dev/null
                if [ -s "$tmp" ]; then
                    cur=$(timeout 5 wl-paste --type "$ty" 2>/dev/null | md5sum)
                    [ "$(md5sum < "$tmp")" != "$cur" ] && wl-copy --type "$ty" < "$tmp"
                fi
                rm -f "$tmp"
                ;;
        esac
    done
}

wayland_to_x &
x_to_wayland &
wait
