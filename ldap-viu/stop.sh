#!/usr/bin/env bash
set -euo pipefail

# The changes made to the tree are lost: the data lives in the containers.
podman pod rm -f --ignore viu
echo "Stopped."
