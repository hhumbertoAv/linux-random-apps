#!/usr/bin/env bash
# Removes everything of the project: the pod, its images and the base
# images. The next ./run.sh downloads and builds everything again.
set -euo pipefail
cd "$(dirname "$0")"

./stop.sh

# -a: also the tagged images, not only the old <none> ones.
podman image prune -a -f --filter label=project=ldap-viu >/dev/null
echo "Project images removed."

# Fails if another container or image still uses one of them.
podman rmi --ignore \
    docker.io/library/alpine:3.22 \
    docker.io/library/debian:trixie-slim \
    docker.io/library/python:3.13-alpine

echo "Clean."
