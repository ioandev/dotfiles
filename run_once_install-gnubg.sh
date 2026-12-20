#!/bin/bash

set -e

. /etc/os-release 2>/dev/null || true

# GNU Backgammon: the engine behind /repos/jev's backgammon coach (opponent and
# move grading). The coach drives it headless via `gnubg -t`.

if command -v gnubg >/dev/null 2>&1; then
    echo "GNU Backgammon already installed, skipping."
    exit 0
fi

echo "Installing GNU Backgammon..."

if [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    yay -S --noconfirm gnubg
else
    sudo apt install -y gnubg
fi

echo "GNU Backgammon installation complete!"
