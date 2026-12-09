#!/usr/bin/env bash
# Manual version: builds the two images and starts the two containers.
# ./stop.sh removes the containers.

set -euo pipefail
cd "$(dirname "$0")"

# Without Docker, use Podman: it takes the same commands.
command -v docker >/dev/null || docker() { podman "$@"; }

echo "==> Building the images"
docker build -t factorial-web ./web
docker build -t factorial-writer ./writer

echo "==> Starting the containers"
# Remove the containers of a previous run, if there are any.
docker rm -f factorial-web factorial-writer 2>/dev/null || true

# -v is the bind mount: the folder ./data of the host is /data in the
# container, read-only (ro) for the web server. -p sends port 8080 of the
# host to port 80 of the container. Without --init, the containers take
# 10 seconds to stop.
mkdir -p data
docker run -d --name factorial-writer --init \
    -v "$PWD/data":/data factorial-writer
docker run -d --name factorial-web --init \
    -v "$PWD/data":/data:ro -p 8080:80 factorial-web

echo "==> Asking http://localhost:8080 three times, one every 5 seconds"
for i in 1 2 3; do
    sleep 5
    curl -s http://localhost:8080
done

echo "==> The containers are still running. ./stop.sh removes them."
