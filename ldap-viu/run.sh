#!/usr/bin/env bash
# Another admin password: LDAP_ADMIN_PASSWORD=secret ./run.sh
# (and the same variable with ./tree.sh)

set -euo pipefail
cd "$(dirname "$0")"

PASSWORD="${LDAP_ADMIN_PASSWORD:-admin}"

echo "==> Removing the pod of a previous run (if any)"
podman pod rm -f --ignore viu

echo "==> Building the images"
podman build -t viu-ldap ./ldap
podman build -t viu-admin ./admin
podman build -t viu-tree ./tree-app

echo "==> Creating the pod viu"
# A pod and not "podman network create": on Ubuntu, the AppArmor profile of
# pasta does not let podman remove a custom network. The containers of a pod
# share localhost, and the ports are published once for the whole pod.
# 3389 on the host because a normal user cannot open ports < 1024.
podman pod create --name viu \
    -p 3389:389 \
    -p 8080:80

echo "==> Starting the OpenLDAP server (viu-ldap)"
podman run -d --name viu-ldap --pod viu \
    -e LDAP_ADMIN_PASSWORD="$PASSWORD" \
    viu-ldap

echo "==> Starting phpLDAPadmin (viu-admin)"
podman run -d --name viu-admin --pod viu viu-admin

echo "==> Waiting for the LDAP server"
# The admin bind only works when slapd is up and the tree is loaded.
for _ in $(seq 30); do
    if podman exec viu-ldap ldapwhoami -x -H ldap://localhost \
            -D "cn=admin,dc=viu,dc=es" -w "$PASSWORD" >/dev/null 2>&1; then
        break
    fi
    sleep 1
done

echo "==> The tree"
./tree.sh

cat <<EOF

Done.
  Web admin:    http://localhost:8080
                Login DN: cn=admin,dc=viu,dc=es    Password: $PASSWORD
  LDAP server:  ldap://localhost:3389
  Print the tree again:     ./tree.sh
  Server log:               podman logs viu-ldap
  Stop and remove it all:   ./stop.sh
EOF
