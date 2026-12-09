#!/usr/bin/env bash
set -euo pipefail

command -v docker >/dev/null || docker() { podman "$@"; }

# The images and ./data stay.
docker rm -f factorial-web factorial-writer 2>/dev/null || true
echo "Stopped."
