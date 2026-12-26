#!/bin/bash

# Podman's Docker-compatible socket for the login user, and DOCKER_HOST pointing
# at it. That is what makes the tools that talk to "Docker" directly work with
# Podman: docker-compose, Testcontainers, an IDE's Docker panel.
# Re-running is safe.
set -e

if systemctl --user show-environment >/dev/null 2>&1; then
    systemctl --user enable --now podman.socket
    echo "podman.socket is on for $USER."
else
    echo "No systemd user session here. Once logged in, run: systemctl --user enable --now podman.socket" >&2
fi

sudo tee /etc/profile.d/podman-docker-host.sh >/dev/null <<'EOF'
# Written by the podman-socket recipe of the dotfiles.
if [ "$(id -u)" -ne 0 ]; then
    export DOCKER_HOST="unix://${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/podman/podman.sock"
    # Testcontainers' clean-up helper (Ryuk) needs a privileged container to reach
    # the socket of rootless Podman. Without it, tests remove their containers
    # themselves when they finish.
    export TESTCONTAINERS_RYUK_DISABLED=true
fi
EOF

echo "DOCKER_HOST is set for new logins (/etc/profile.d/podman-docker-host.sh)."
