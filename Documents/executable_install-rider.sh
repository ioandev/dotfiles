#!/bin/bash
# Installs JetBrains Rider, the IDE for C# and .NET, into your home folder.
#
#   ~/Documents/install-rider.sh              the current release
#   ~/Documents/install-rider.sh 2026.2.1     a specific version
#   ~/Documents/install-rider.sh --remove     take it out again
#
# Nothing needs sudo. It downloads about 2.7 GB from JetBrains, checks the
# download against JetBrains' own checksum and unpacks it to ~/.local/opt/rider.
# Afterwards Rider is in the launcher (Mod+Space, "Rider"), or type: rider
#
# Licence: Rider asks at its first start. It is free for non-commercial use
# with a JetBrains account (Help > Manage Subscriptions > Non-commercial use).
set -euo pipefail

DEST=$HOME/.local/opt/rider
LAUNCHER=$HOME/.local/share/applications/jetbrains-rider.desktop
LINK=$HOME/.local/bin/rider
DOWNLOADS=${XDG_CACHE_HOME:-$HOME/.cache}/install-rider
API='https://data.services.jetbrains.com/products/releases?code=RD&type=release'

say() { printf '\n==> %s\n' "$*"; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
trap 'rc=$?; (( rc == 0 )) || echo "install-rider.sh stopped with an error (exit $rc). Nothing that was installed before has been changed unless it says so above." >&2' EXIT

want=''
case ${1-} in
    -h|--help) sed -n '2,/^set -euo/{/^set -euo/d;s/^# \{0,1\}//;p}' "$0"; exit 0 ;;
    --remove)
        rm -rf "$DEST" "$LAUNCHER" "$LINK" "$DOWNLOADS"
        echo "Rider is removed. Its settings and licence stay in ~/.config/JetBrains and ~/.local/share/JetBrains."
        exit 0 ;;
    -*) die "Unknown option: $1  (see --help)" ;;
    *) want=${1-} ;;
esac

for tool in curl python3 tar sha256sum; do
    command -v "$tool" >/dev/null || die "'$tool' is needed and not installed."
done

say "Asking JetBrains which release to take"
[[ -n $want ]] || API+='&latest=true'
release=$(curl -fsSL --retry 3 "$API" | WANT=$want python3 -c '
import json, os, sys
want = os.environ["WANT"]
releases = json.load(sys.stdin)["RD"]
for r in releases:
    if (not want or r["version"] == want) and "linux" in r.get("downloads", {}):
        d = r["downloads"]["linux"]
        print(r["version"], d["link"], d["checksumLink"], d["size"])
        break
else:
    sys.exit("no such Rider release for Linux: " + (want or "latest"))
') || die "Could not find the release. Is the VM online?"
read -r version url checksum_url size <<<"$release"
archive=$DOWNLOADS/${url##*/}
echo "Rider $version, $(( size / 1048576 )) MB"

if [[ -x $DEST/bin/rider && -f $DEST/.installed-version && $(<"$DEST/.installed-version") == "$version" ]]; then
    echo "Rider $version is already installed in $DEST. Start it from the launcher, or type: rider"
    exit 0
fi

# The archive and the unpacked copy sit next to each other for a moment.
need_kb=$(( size / 1024 * 5 / 2 + 1048576 ))
free_kb=$(df -Pk "$HOME" | awk 'NR==2 {print $4}')
(( free_kb > need_kb )) || die "Not enough room in $HOME: $(( free_kb / 1048576 )) GB free, about $(( need_kb / 1048576 )) GB needed."

say "Downloading (it carries on where it stopped if you run this again)"
mkdir -p "$DOWNLOADS"
curl -fL --retry 5 --retry-delay 3 -C - --progress-bar -o "$archive" "$url" || die "The download failed. Run the script again to carry on."

say "Checking the download"
expected=$(curl -fsSL --retry 3 "$checksum_url" | awk '{print $1}')
[[ ${#expected} -eq 64 ]] || die "Could not get JetBrains' checksum for this file."
actual=$(sha256sum "$archive" | awk '{print $1}')
if [[ $actual != "$expected" ]]; then
    rm -f "$archive"
    die "The download is damaged (checksum differs). It was deleted: run the script again."
fi
echo "Checksum matches."

say "Unpacking to $DEST"
rm -rf "$DEST.new"
mkdir -p "$DEST.new"
tar -xzf "$archive" -C "$DEST.new" --strip-components=1
[[ -x $DEST.new/bin/rider || -x $DEST.new/bin/rider.sh ]] || die "The archive does not look like Rider. Nothing was installed."
[[ -x $DEST.new/bin/rider ]] || ln -s rider.sh "$DEST.new/bin/rider"

# niri is a Wayland compositor. Through the X11 layer a JetBrains IDE shows its
# splash screen and then no window (the dotfiles' README has the Android Studio
# case); its own Wayland toolkit works.
if [[ ${XDG_SESSION_TYPE-} == wayland || -n ${WAYLAND_DISPLAY-} || -n ${NIRI_SOCKET-} ]] || command -v niri >/dev/null 2>&1; then
    options=$DEST.new/bin/rider64.vmoptions
    grep -qs -- '-Dawt.toolkit.name=' "$options" || echo '-Dawt.toolkit.name=WLToolkit' >> "$options"
fi
echo "$version" > "$DEST.new/.installed-version"

rm -rf "$DEST"
mv "$DEST.new" "$DEST"

mkdir -p "$(dirname "$LAUNCHER")" "$(dirname "$LINK")"
cat > "$LAUNCHER" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Rider
GenericName=C# and .NET IDE
Comment=JetBrains Rider $version
Exec="$DEST/bin/rider" %f
Icon=$DEST/bin/rider.svg
Terminal=false
Categories=Development;IDE;
StartupWMClass=jetbrains-rider
StartupNotify=true
DESKTOP
ln -sfn "$DEST/bin/rider" "$LINK"
update-desktop-database "$(dirname "$LAUNCHER")" >/dev/null 2>&1 || true
rm -rf "$DOWNLOADS"

say "Rider $version is installed"
cat <<DONE
Start it from the launcher (Mod+Space, "Rider"), or type:  $LINK

The first start takes a minute and asks about the licence. It is free for
non-commercial use with a JetBrains account:
    Help > Manage Subscriptions > Non-commercial use
It finds the .NET SDKs in /usr/share/dotnet by itself ($(dotnet --list-sdks 2>/dev/null | awk '{print $1}' | tr '\n' ' ')).
DONE
