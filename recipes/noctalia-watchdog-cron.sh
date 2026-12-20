#!/bin/bash
#
# Keep ~/.local/bin/noctalia-watchdog.sh running. It respawns the noctalia shell 5 s after
# it dies (typically when systemd stops noctalia's whole scope because the kernel OOM-killed
# an app launched from it), puts the lock screen back if the session was locked, and shows a
# notification once you've unlocked. See the script header for details.
#
# Runs every minute like the compose crons, but the watchdog is a long-running loop that holds a
# flock. Every tick after the first exits at once, and if the watchdog itself dies (OOM, a
# cronie restart) it's back within a minute.

set -e

SCRIPT="$HOME/.local/bin/noctalia-watchdog.sh"
LOG_FILE="$HOME/.local/state/noctalia-watchdog.log"
MARKER="noctalia-watchdog.sh"
CRON_LINE="* * * * * $SCRIPT >> $LOG_FILE 2>&1"

echo "Configuring cron job for the noctalia watchdog..."

mkdir -p "$(dirname "$LOG_FILE")"

if crontab -l 2>/dev/null | grep -qxF "$CRON_LINE"; then
    echo "Cron job already up to date, skipping."
else
    # Replace any older version of the line rather than adding a second one.
    (crontab -l 2>/dev/null | grep -vF "$MARKER"; echo "$CRON_LINE") | crontab -
    echo "Cron job installed."
fi
