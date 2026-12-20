#!/bin/bash

# Claude Code, the native build: installs ~/.local/bin/claude, which keeps itself
# up to date. Signing in is still by hand (run `claude` once).
set -e

if command -v claude >/dev/null 2>&1 || [ -x "$HOME/.local/bin/claude" ]; then
    echo "Claude Code is already installed."
    exit 0
fi

echo "Installing Claude Code..."
curl -fsSL https://claude.ai/install.sh | bash
echo "Claude Code installed. Run 'claude' to sign in."
