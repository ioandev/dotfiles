#!/bin/bash

# Installs apps that no machine gets by itself: the groups of the `extras` profile in
# .chezmoidata/machine.yaml.
#
#   ./install-extra.sh                 list them (+ installed here, - not)
#   ./install-extra.sh NAME...         install these
#   ./install-extra.sh -n NAME...      only show what would be done

set -e

src=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
as_extras=(--source "$src" --override-data '{"profile":"extras"}')
manifest=$(chezmoi "${as_extras[@]}" execute-template '{{ template "machine-manifest" (dict "data" . "all" false) }}')
items() { awk -F'|' -v g="$1" -v k="$2" '$2 == g && $3 == k {print $4}' <<<"$manifest"; }
names=$(awk -F'|' '!seen[$2]++ {print $2}' <<<"$manifest")

. /etc/os-release 2>/dev/null || true
if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then pm=arch; else pm=apt; fi
missing() {   # packages of group $1, kind $2, that are not installed
    local -a p; mapfile -t p < <(items "$1" "$2")
    (( ${#p[@]} )) || return 0
    if [[ $pm == arch ]]; then pacman -T "${p[@]}" || true
    else for x in "${p[@]}"; do dpkg -s "$x" >/dev/null 2>&1 || echo "$x"; done; fi
}
state="${XDG_STATE_HOME:-$HOME/.local/state}/chezmoi-recipes"
hash_of() { sha256sum < "$src/recipes/$1.sh" | cut -d' ' -f1; }

dry=0
[[ "$1" == -n ]] && { dry=1; shift; }

if (( ! $# )); then
    for n in $names; do
        have=+ kinds="arch aur"; [[ $pm == apt ]] && kinds=apt
        for k in $kinds; do [[ -z "$(missing "$n" $k)" ]] || have=-; done
        for r in $(items "$n" recipe); do
            # A recipe has run here, or the app it is named after is there anyway.
            [[ -f "$state/$r" ]] || { [[ $pm == arch ]] && pacman -Qq "$r" "$r-bin" 2>/dev/null | grep -q .; } || have=-
        done
        echo " $have $n"
    done
    exit 0
fi

for n in "$@"; do
    grep -qxF -- "$n" <<<"$names" || { echo "No extra called '$n'. Run $0 to list them." >&2; exit 1; }
done

run() { echo "+ $*"; (( dry )) || "$@"; }

for n in "$@"; do
    echo "== $n"
    if [[ $pm == arch ]]; then
        mapfile -t p < <(missing "$n" arch); (( ${#p[@]} )) && run sudo pacman -S --noconfirm --needed -- "${p[@]}"
        mapfile -t p < <(missing "$n" aur)
        if (( ${#p[@]} )); then
            helper=$(command -v yay || command -v paru) || { echo "$n needs yay or paru." >&2; exit 1; }
            run "$helper" -S --noconfirm --needed -- "${p[@]}"
        fi
    else
        mapfile -t p < <(missing "$n" apt); (( ${#p[@]} )) && run sudo apt install -y -- "${p[@]}"
    fi
    for r in $(items "$n" recipe); do
        run env CHEZMOI_SOURCE_DIR="$src" "$src/recipes/$r.sh"
        (( dry )) || { mkdir -p "$state"; hash_of "$r" > "$state/$r"; }
    done
    mapfile -t f < <(items "$n" file | sed "s|^|$HOME/|")
    (( ${#f[@]} )) && run chezmoi "${as_extras[@]}" apply -- "${f[@]}"
done
(( dry )) || echo "Done."
