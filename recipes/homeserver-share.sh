#!/bin/bash

# The home server's network share as an entry in Dolphin's Places:
# smb://<user>@homeserver.local/hdd. The server offers it on the home network
# only, not over Tailscale (SAMBA_NETWORK in ~/Documents/repos/server-local).
# Re-running is safe: an entry that is already there is left alone.
set -e

. /etc/os-release 2>/dev/null || true

echo "Installing Dolphin's network-share support..."

if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    sudo pacman -S --noconfirm --needed kio-extras
else
    sudo apt install -y kio-extras
fi

echo "Adding the home server's share to Dolphin's Places..."

python3 - << 'EOF'
import os, re, time

places = os.path.expanduser("~/.local/share/user-places.xbel")
href = "smb://%s@homeserver.local/hdd" % os.environ.get("USER", "")

if not os.path.exists(places):
    # Dolphin writes this file with its default places on first start; making
    # it here would leave those out.
    print("No Places file yet: start Dolphin once, then run this recipe again.")
    raise SystemExit(0)

text = open(places).read()
if href in text:
    print("Already there.")
    raise SystemExit(0)

entry = """ <bookmark href="%s">
  <title>homeserver hdd</title>
  <info>
   <metadata owner="http://freedesktop.org">
    <bookmark:icon name="folder-remote"/>
   </metadata>
   <metadata owner="http://www.kde.org">
    <ID>%d/0</ID>
   </metadata>
  </info>
 </bookmark>
""" % (href, int(time.time()))

# After the last folder entry, so it sits with the other places.
folders = list(re.finditer(r' <bookmark href="file://.*?</bookmark>\n', text, re.S))
at = folders[-1].end() if folders else text.rindex("</xbel>")
open(places, "w").write(text[:at] + entry + text[at:])
print("Added: " + href)
EOF

echo "homeserver-share complete!"
