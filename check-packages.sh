#!/bin/bash

# Shows what chezmoi installs on a machine, resolved from .chezmoidata/machine.yaml.
#
#   ./check-packages.sh            this machine's profile
#   ./check-packages.sh guest      preview another profile
#
# Packages are marked + (installed here) or - (missing here); recipes are marked
# + (already ran here in their current version) or - (will run on the next
# chezmoi apply). Nothing is installed or run.

set -e

profile_args=()
[[ -n "$1" ]] && profile_args=(--override-data "{\"profile\":\"$1\"}")

manifest=$(chezmoi execute-template "${profile_args[@]}" \
    '{{ .profile }}{{ "\n" }}{{ template "machine-manifest" (dict "data" . "all" true) }}')
profile=$(head -n 1 <<<"$manifest")
manifest=$(tail -n +2 <<<"$manifest")
src=$(chezmoi source-path)

. /etc/os-release 2>/dev/null || true
if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    kinds="arch aur"
    installed() { [[ -z "$(pacman -T "$1" 2>/dev/null)" ]]; }   # -T honours "provides"
else
    kinds="apt"
    installed() { dpkg -s "$1" >/dev/null 2>&1; }
fi

state="${XDG_STATE_HOME:-$HOME/.local/state}/chezmoi-recipes"
all_recipes=$(cd "$src/recipes" && ls *.sh | sed 's/\.sh$//')
# Before machine-setup has ever run here, fall back to chezmoi's own record of
# run_once scripts - the same take-over machine-setup does on its first run.
ran=""
[[ -d "$state" ]] || ran=$(chezmoi state dump --format=json | grep -oE '[0-9a-f]{64}' | sort -u || true)
recipe_done() {
    local file="$src/recipes/$1.sh" h
    [[ -f "$file" ]] || return 1
    h=$(sha256sum < "$file" | cut -d' ' -f1)
    if [[ -d "$state" ]]; then
        [[ -f "$state/$1" && $(cut -d' ' -f1 "$state/$1") == "$h" ]]
    else
        grep -qxF "$h" <<<"$ran"
    fi
}

echo "Profile: $profile    (packages shown for: $kinds)"

missing=0
pending=0
for group in $(awk -F'|' '!seen[$2]++ {print $2}' <<<"$manifest"); do
    rows=$(grep "^[a-z]*|$group|" <<<"$manifest")
    [[ "$rows" == on\|* ]] || continue
    echo ""
    echo "[$group]"
    pkgs=""
    for kind in $kinds; do
        for name in $(awk -F'|' -v k="$kind" '$3 == k {print $4}' <<<"$rows"); do
            if installed "$name"; then pkgs+=" +$name"; else pkgs+=" -$name"; missing=$((missing + 1)); fi
            [[ "$kind" == aur ]] && pkgs+="(aur)"
        done
    done
    [[ -n "$pkgs" ]] && echo "  packages:$pkgs" | fold -s -w 100 | sed '2,$s/^/           /'
    recipes=""
    for name in $(awk -F'|' '$3 == "bootstrap" || $3 == "recipe" {print $4}' <<<"$rows"); do
        if recipe_done "$name"; then recipes+=" +$name"; else recipes+=" -$name"; pending=$((pending + 1)); fi
    done
    [[ -n "$recipes" ]] && echo "  recipes: $recipes" | fold -s -w 100 | sed '2,$s/^/           /'
    files=$(awk -F'|' '$3 == "file" {print $4}' <<<"$rows" | tr '\n' ' ')
    [[ -n "$files" ]] && echo "  files:    $files"
done

off=$(awk -F'|' '$1 == "off" {print $2}' <<<"$manifest" | sort -u | tr '\n' ' ')
echo ""
echo "Not on this profile: ${off:-(nothing)}"
echo "Missing packages here: $missing    Recipes still to run here: $pending"

# Sanity checks on machine.yaml itself.
status=0
listed=$(awk -F'|' '$3 == "bootstrap" || $3 == "recipe" {print $4}' <<<"$manifest")
while read -r name; do
    grep -qxF "$name" <<<"$all_recipes" || { echo "WARNING: machine.yaml lists recipe '$name' but recipes/$name.sh does not exist" >&2; status=1; }
done <<<"$listed"
while read -r name; do
    grep -qxF "$name" <<<"$listed" || { echo "WARNING: recipes/$name.sh is in no group, so it never runs" >&2; status=1; }
done <<<"$all_recipes"
dups=$( { echo "$listed"; awk -F'|' '$3 == "file" {print $4}' <<<"$manifest"; } | sort | uniq -d)
[[ -n "$dups" ]] && { echo "WARNING: listed in more than one group (must be exactly one): $dups" >&2; status=1; }
exit $status
