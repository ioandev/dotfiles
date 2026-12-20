#!/bin/bash
#
# Keep this machine running as the "tower" transcriber worker against production.
#
# Same shape as run_once_configure-ollama-compose-cron.sh: a per-minute `up -d`, which is a
# no-op while the stack is healthy and brings it back after a reboot, a podman restart, or an
# OOM kill. `restart: unless-stopped` alone does not survive a reboot on rootless podman
# without lingering enabled, which is what this cron is really covering.
#
# Two differences from the ollama entry, both deliberate:
#   flock  — the FIRST tick has to build a ~1 GB image (whisper.cpp compiles from source, minutes).
#            Without the lock, every subsequent minute starts a second, third, fourth concurrent
#            build of the same thing before the first finishes.
#   a log  — a silent per-minute cron that quietly fails to build is indistinguishable from a
#            healthy one. `up -d` on a running stack is nearly silent, so this stays small.
#
# The compose file and its .env live in ~/Documents/repos (not a git repo) because the env file
# holds this machine's real worker key.

set -e

REPO_DIR="/home/nordic/Documents/repos"
COMPOSE_FILE="./docker-compose.transcriber-worker.yml"
ENV_FILE="./.env.transcriber-worker"
LOG_FILE="/home/nordic/.local/state/transcriber-worker-cron.log"
LOCK_FILE="/tmp/transcriber-worker-compose.lock"

CRON_CMD="/usr/bin/flock -n $LOCK_FILE -c 'cd $REPO_DIR && podman compose -f $COMPOSE_FILE --env-file $ENV_FILE up -d' >> $LOG_FILE 2>&1"
CRON_LINE="* * * * * $CRON_CMD"

echo "Configuring cron job for the transcriber worker compose..."

mkdir -p "$(dirname "$LOG_FILE")"

if crontab -l 2>/dev/null | grep -qF "$COMPOSE_FILE"; then
    echo "Cron job already exists, skipping."
else
    (crontab -l 2>/dev/null; echo "$CRON_LINE") | crontab -
    echo "Cron job added."
fi
