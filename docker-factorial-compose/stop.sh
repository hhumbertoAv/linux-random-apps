#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

command -v docker >/dev/null || docker() { podman "$@"; }

# The images and ./data stay.
docker compose down
echo "Stopped."
