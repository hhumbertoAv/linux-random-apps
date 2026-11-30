#!/usr/bin/env bash
set -euo pipefail

# The app runs inside the pod, so the LDAP server is on localhost.
podman run --rm --pod viu \
    -e LDAP_URL=ldap://localhost:389 \
    -e LDAP_BASE_DN=dc=viu,dc=es \
    -e LDAP_BIND_DN=cn=admin,dc=viu,dc=es \
    -e LDAP_PASSWORD="${LDAP_ADMIN_PASSWORD:-admin}" \
    viu-tree
