#!/bin/bash

# Writes ONE markdown file with ONE table covering every machine profile: each package,
# recipe and file from .chezmoidata/machine.yaml is a row, with a column per profile -
# ✅ where chezmoi would install / run it on that machine, empty where not.
#
#   ./machine-checklist.sh                 writes machine-checklist.md here
#   ./machine-checklist.sh -o ~/todo.md    choose the output file
#   ./machine-checklist.sh --pm apt        show Debian package names (default: this system's)
#
# Rows are in the order machine-setup runs them. Nothing is installed or run.

set -e

pm="" out="machine-checklist.md"
while (( $# )); do
    case "$1" in
        --pm)        pm=$2; shift 2 ;;
        -o|--output) out=$2; shift 2 ;;
        -h|--help)   sed -n '3,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *)           echo "unknown argument: $1" >&2; exit 2 ;;
    esac
done

if [[ -z "$pm" ]]; then
    . /etc/os-release 2>/dev/null || true
    if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then pm=arch; else pm=apt; fi
fi
case "$pm" in
    arch) kinds="arch aur" ;;
    apt)  kinds="apt" ;;
    *)    echo "--pm must be arch or apt" >&2; exit 2 ;;
esac

src=$(chezmoi source-path)
# "profile|group group ..." per profile, then every item of every group.
profile_rows=$(chezmoi execute-template '{{ range $p, $gs := .profiles }}{{ $p }}|{{ join " " $gs }}{{ "\n" }}{{ end }}')
manifest=$(chezmoi execute-template '{{ template "machine-manifest" (dict "data" . "all" true) }}')
profiles=$(cut -d'|' -f1 <<<"$profile_rows")
groups=$(awk -F'|' '!seen[$2]++ {print $2}' <<<"$manifest")

in_profile() {   # in_profile <profile> <group>
    grep -qE "^$1\|(.* )?$2( .*)?$" <<<"$profile_rows"
}
rows() { awk -F'|' -v g="$1" -v k="$2" '$2 == g && $3 == k {print $4}' <<<"$manifest"; }

# First comment line of a recipe, as a short description (empty if it has none).
describe() {
    sed -n '2,6{/^# *[A-Za-z]/{s/^# *//;p;q}}' "$src/recipes/$1.sh" 2>/dev/null | cut -c1-90 | sed 's/|/\\|/g'
}

header="| Group | Type | Item |"; rule="|---|---|---|"
for p in $profiles; do header+=" $p |"; rule+=":---:|"; done

# One table row, then ✅ (or an empty cell) per profile for the item's group.
row() {   # row <group> <type> <item text>
    local line="| $1 | $2 | $3 |" p
    for p in $profiles; do
        if in_profile "$p" "$1"; then line+=" ✅ |"; else line+="  |"; fi
    done
    echo "$line"
}
recipe_row() {   # recipe_row <group> <type> <recipe>
    local d; d=$(describe "$3")
    row "$1" "$2" "\`$3\`${d:+ — $d}"
}

{
    echo "# Machine checklist"
    echo ""
    echo "Generated $(date +%F) from \`.chezmoidata/machine.yaml\`. ✅ = chezmoi installs / runs it on that profile; empty = not on that profile. The \`extras\` column is what no machine gets by itself (\`./install-extra.sh\`). Package names for: **$pm**."
    echo ""
    echo "Rows are in the order machine-setup works: first the recipes that run before packages, then packages, then recipes, then group-only files."
    echo ""
    echo "$header"
    echo "$rule"
    for g in $groups; do
        for r in $(rows "$g" bootstrap); do recipe_row "$g" "recipe (before packages)" "$r"; done
    done
    for g in $groups; do
        for k in $kinds; do
            type=package; [[ $k == aur ]] && type="package (AUR)"
            for p in $(rows "$g" "$k" | awk '!seen[$0]++'); do row "$g" "$type" "$p"; done
        done
    done
    for g in $groups; do
        for r in $(rows "$g" recipe); do recipe_row "$g" recipe "$r"; done
    done
    for g in $groups; do
        for f in $(rows "$g" file); do row "$g" file "\`~/$f\`"; done
    done
} > "$out"

echo "Wrote $out: $(( $(grep -c '^| ' "$out") - 1 )) rows x $(wc -w <<<"$profiles") profiles ($(tr '\n' ' ' <<<"$profiles" | sed 's/ $//'))"
