#!/bin/bash

# gitleaks (secret scanner): the server-20 auto-commit and post-mortem scripts (/repos/server-20/scripts/redact.py)
# use it to strip secret-looking lines from Claude-written commit messages and post-mortems.

set -e

. /etc/os-release 2>/dev/null || true

echo "Installing gitleaks..."

if command -v gitleaks >/dev/null 2>&1; then
    echo "gitleaks already installed: $(gitleaks version)"
elif [[ "$ID" == "manjaro" ]] || [[ "$ID_LIKE" == *"arch"* ]]; then
    sudo pacman -S --noconfirm gitleaks
elif [[ "$(uname -s)" == "Darwin" ]]; then
    brew install gitleaks
else
    sudo apt install -y gitleaks
fi

echo "gitleaks installation complete!"
