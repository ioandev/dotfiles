#!/bin/bash

# Pick extras (apps no machine gets by itself) from a list.
#
#   1. ./install-extra-custom.sh     writes extras-to-install.md, a box per app
#   2. tick the ones you want, - [x], and save
#   3. ./install-extra-custom.sh     installs those, then removes the file
#
# If one fails, the file stays with only what is left to install ticked; run it again to
# retry. To start over, delete the file. To install by name: ./install-extra.sh NAME...

set -e

src=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
list="$src/extras-to-install.md"

# ---------------------------------------------------------------- first run: the list

if [[ ! -e "$list" ]]; then
    status=$("$src/install-extra.sh")     # " + name" installed here, " - name" not
    # name|topic|about, in the order of the extras profile
    about=$(chezmoi --source "$src" execute-template \
        '{{ range .profiles.extras }}{{ $g := index $.groups . }}{{ . }}|{{ get $g "topic" | default "Other" }}|{{ get $g "about" }}{{ "\n" }}{{ end }}')
    have=$(awk '$1 == "+" {print $2}' <<<"$status" | paste -sd, | sed 's/,/, /g')
    todo=$(awk -F'|' 'NR == FNR { split($0, f, " "); if (f[1] == "-") want[f[2]] = 1; next } $1 in want' \
        <(echo "$status") <(echo "$about"))
    if [[ -z "$todo" ]]; then
        echo "Every extra is already installed here."
        exit 0
    fi
    {
        echo "# Which extras should be installed on $(uname -n)?"
        echo ""
        echo "Put an \`x\` in the box, \`- [x]\`, for each app you want, save, and run"
        echo "\`./install-extra-custom.sh\` again. It installs them and removes this file."
        while read -r topic; do
            echo ""
            echo "## $topic"
            awk -F'|' -v t="$topic" '$2 == t { print "- [ ] " $1 ($3 ? " — " $3 : "") }' <<<"$todo"
        done < <(cut -d'|' -f2 <<<"$todo" | sort -u)
        if [[ -n "$have" ]]; then
            echo ""
            echo "Already installed here: $have"
        fi
    } > "$list.new"
    mv "$list.new" "$list"
    echo "Tick the apps you want in this file, save it, and run this again:"
    echo "  $list"
    exit 0
fi

# ---------------------------------------------------------------- next run: install

mapfile -t picked < <(sed -nE 's/^[[:space:]]*[-*][[:space:]]*\[[[:space:]]*[xX][[:space:]]*\][[:space:]]*([A-Za-z0-9._-]+).*/\1/p' "$list")
if (( ! ${#picked[@]} )); then
    echo "Nothing is ticked yet. Put an x in the boxes, - [x], save, and run this again:"
    echo "  $list"
    exit 1
fi

echo "Installing: ${picked[*]}"
failed=()
for name in "${picked[@]}"; do
    if "$src/install-extra.sh" "$name"; then
        # Done: untick it, so that a retry does not install it again.
        sed -i -E "s/^([[:space:]]*[-*][[:space:]]*)\[[[:space:]]*[xX][[:space:]]*\]([[:space:]]*${name//./\\.}([^A-Za-z0-9._-]|$))/\1[ ]\2/" "$list"
    else
        failed+=("$name")
    fi
done

if (( ${#failed[@]} )); then
    echo ""
    echo "Not installed: ${failed[*]}" >&2
    echo "They are still ticked. Run this again to retry:" >&2
    echo "  $list" >&2
    exit 1
fi
rm "$list"
echo "All installed; removed ${list##*/}."
