#!/bin/bash

# The database images that interview tasks ask for, pulled ahead of time so that
# the first "docker compose up" starts in seconds. They go into the login user's
# (rootless) Podman storage.
# Re-running pulls the newest build of each tag.
set -e

IMAGES=(
    mcr.microsoft.com/mssql/server:2022-latest
    docker.io/library/postgres:17
    docker.io/library/redis:7
)

for image in "${IMAGES[@]}"; do
    echo "Pulling $image..."
    podman pull --quiet "$image" || { sleep 5; podman pull --quiet "$image"; }
done

echo ""
podman images --format '{{.Repository}}:{{.Tag}}  {{.Size}}'
echo "Container images ready."
