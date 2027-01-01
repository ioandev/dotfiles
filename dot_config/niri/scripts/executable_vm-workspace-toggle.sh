#!/usr/bin/env bash

# Moving between the host and its VMs (host only). niri's config binds it as:
#   Win+Delete   (no argument)  in a VM: the host window you used last;
#                               on the host: the VM you used last
#   Alt+0        0              the host window you used last before the VM
#   Alt+1..9     N              VM number N, the oldest being 1. All defined VMs count,
#                               running or not, so a number does not change when one is off.

URI=qemu:///session

# Leaving the VM strands Win or Alt inside the guest: the guest saw it go down (the
# VM window had focus when you pressed it), but niri takes the other key and moves
# focus away before you let go, so the guest never sees it come up.
# Back in the VM it still thinks Win is held, and F lands as Win+F.
# Fix: tap the modifier in the VM being left, straight through QEMU (press +
# release), which leaves it up. In the background, so the focus switch stays instant.
release_guest_modifier() {   # keys to tap
    local dom
    timeout 3 virsh -q -c "$URI" list --name 2>/dev/null | while read -r dom; do
        [ -n "$dom" ] && [ "$(window_of "$dom")" = "$focused" ] || continue
        timeout 3 virsh -q -c "$URI" send-key "$dom" --codeset linux "$@" >/dev/null 2>&1
    done
}

# Names of all VMs, oldest first. libvirt keeps no creation date, so it is the day
# the VM's oldest disk file was made (install ISOs and shared base images do not count).
vms_by_age() {
    local dom disk born oldest
    virsh -q -c "$URI" list --all --name | while read -r dom; do
        [ -n "$dom" ] || continue
        oldest=9999999999
        while read -r disk; do
            born=$(stat -c %W "$disk" 2>/dev/null) || continue
            (( born > 0 && born < oldest )) && oldest=$born
        done < <(virsh -q -c "$URI" domblklist "$dom" --details | awk '$2 == "disk" { $1=$2=$3=""; sub(/^ +/, ""); print }')
        printf '%s\t%s\n' "$oldest" "$dom"
    done | sort -n | cut -f2-
}

# VM windows are the ones titled "<name> on QEMU/KVM ..."; virt-manager's own list is not one.
windows="$(niri msg -j windows)"
is_vm='(((.app_id // "") | ascii_downcase | contains("virt-manager")) and ((.title // "") | contains(" on QEMU/KVM")))'

newest() {   # $1 = true: VM window used last, false: host window used last
    jq -r --argjson vm "$1" "
        [ .[] | select(.is_focused | not) | select($is_vm == \$vm) ]
        | max_by([.focus_timestamp.secs // 0, .focus_timestamp.nanos // 0]) | .id // empty
    " <<<"$windows"
}

window_of() {   # $1 = VM name. The window shows the VM's title if it has one.
    local label
    label="$(virsh -q -c "$URI" desc --title "$1" 2>/dev/null)"
    # While the mouse is locked in, "Press ... to release pointer. " comes first.
    jq -r --arg l "${label:-$1} on QEMU/KVM" "
        [ .[] | select($is_vm) | select((.title | sub(\"^Press .*? pointer[.] \"; \"\")) | startswith(\$l)) ]
        | first | .id // empty
    " <<<"$windows"
}

focused="$(jq -r '.[] | select(.is_focused) | .id' <<<"$windows")"
in_vm="$(jq -r "any(.[]; .is_focused and $is_vm)" <<<"$windows")"

case "${1:-toggle}" in
toggle)
    if [ "$in_vm" = true ]; then target="$(newest false)"; else target="$(newest true)"; fi
    keys=(KEY_LEFTMETA KEY_RIGHTMETA) ;;
0)
    [ "$in_vm" = true ] || exit 0   # already on the host
    target="$(newest false)"
    keys=(KEY_LEFTALT) ;;
[1-9])
    mapfile -t vms < <(vms_by_age)
    vm="${vms[$1 - 1]:-}"
    if [ -z "$vm" ]; then
        notify-send -a "VMs" "No VM number $1" "There are ${#vms[@]}."
        exit 0
    fi
    target="$(window_of "$vm")"
    if [ -z "$target" ]; then
        if [ "$(virsh -q -c "$URI" domstate "$vm")" = running ]; then
            "$HOME/.local/bin/vm-console" "$vm"
        else
            notify-send -a "VMs" "$vm is not running"
        fi
        exit 0
    fi
    # Already there: nothing to do.
    [ "$focused" = "$target" ] && exit 0
    keys=(KEY_LEFTALT) ;;
*)  echo "usage: ${0##*/} [0-9]" >&2; exit 1 ;;
esac

[ "$in_vm" = true ] && release_guest_modifier "${keys[@]}" &

if [ -n "$target" ]; then
    niri msg action focus-window --id "$target"
elif [ "$in_vm" = true ]; then
    niri msg action focus-workspace-down   # nothing but VMs open: still get out
fi
