#!/usr/bin/env bash
# Compose version: builds the two images and starts the two containers
# described in compose.yaml. ./stop.sh removes the containers.

set -euo pipefail
cd "$(dirname "$0")"

# Without Docker, use Podman: it takes the same commands.
command -v docker >/dev/null || docker() { podman "$@"; }

echo "==> Building the images and starting the containers"
mkdir -p data
docker compose up -d --build

echo "==> Asking http://localhost:8080 three times, one every 5 seconds"
for i in 1 2 3; do
    sleep 5
    curl -s http://localhost:8080
done

echo "==> The containers are still running. ./stop.sh removes them."
