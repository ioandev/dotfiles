#!/bin/bash
# Enable the server-20 auto-commit units (timer every 5 min + commit at shutdown/logout) where /repos/server-20 exists.
# The units come from dot_config/systemd/user/server20-autocommit*. They also need gitleaks (sudo pacman -S gitleaks)
# for Claude-written commit messages; without it they commit with a plain file list.
[ -x /repos/server-20/scripts/autocommit ] || exit 0
systemctl --user daemon-reload
systemctl --user enable --now server20-autocommit.timer server20-autocommit-shutdown.service
