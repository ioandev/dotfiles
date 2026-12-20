#!/bin/bash
#
# Make the user manager pick up ~/.config/systemd/user/app-niri-noctalia-.scope.d/oom-policy.conf
# (deployed by chezmoi before this runs). A reload also applies it to the noctalia scope that's
# already running, so no re-login is needed.

set -e

if ! systemctl --user show-environment >/dev/null 2>&1; then
    echo "No systemd user session; the noctalia scope OOM policy applies from the next login."
    exit 0
fi

echo "Reloading the systemd user manager for the noctalia scope OOM policy..."
systemctl --user daemon-reload
