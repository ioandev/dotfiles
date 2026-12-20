#!/usr/bin/env bash

# Win+Delete escape-from-VM toggle (host only):
#   - default: focus screen 1 (DP-1), then go to the next workspace
#   - if already on DP-1 workspace 2: go back to workspace 1 and focus virt-manager

OUTPUT="DP-1"

# Leaving the VM strands Win inside the guest: the guest saw Win go down (the
# VM window had focus when you pressed it), but niri takes Delete and moves
# focus away before you let go of Win, so the guest never sees Win come up.
# Back in the VM it still thinks Win is held, and F lands as Win+F.
# Fix: tap Win in every running guest straight through QEMU (press + release),
# which leaves it up. Only when escaping from virt-manager, and in the
# background so the focus switch stays instant.
release_guest_super() {
    local dom
    timeout 3 virsh -q -c qemu:///session list --name 2>/dev/null | while read -r dom; do
        [ -n "$dom" ] || continue
        timeout 3 virsh -q -c qemu:///session send-key "$dom" --codeset linux \
            KEY_LEFTMETA KEY_RIGHTMETA >/dev/null 2>&1
    done
}

focused_app="$(niri msg -j focused-window | jq -r '.app_id // empty')"
case "${focused_app,,}" in
    *virt-manager*) release_guest_super & ;;
esac

read -r cur_idx cur_out < <(
    niri msg -j workspaces | jq -r '
        .[] | select(.is_focused == true) | "\(.idx) \(.output)"
    ' | head -n1
)

if [ "$cur_out" = "$OUTPUT" ] && [ "$cur_idx" = "2" ]; then
    niri msg action focus-workspace 1
    win_id="$(
        niri msg -j windows | jq -r '
            [ .[] | select(.app_id != null and (.app_id | ascii_downcase | contains("virt-manager"))) ]
            | first | .id // empty
        '
    )"
    [ -n "$win_id" ] && niri msg action focus-window --id "$win_id"
else
    niri msg action focus-monitor "$OUTPUT"
    niri msg action focus-workspace-down
fi
