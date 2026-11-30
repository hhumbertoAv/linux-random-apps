#!/bin/sh
set -eu

CONF=/etc/openldap/slapd.conf
DATA=/var/lib/openldap/openldap-data

# The hash ({SSHA}...) can contain "/", so sed uses "|" as delimiter.
HASH=$(slappasswd -s "$LDAP_ADMIN_PASSWORD")
sed "s|@ROOTPW@|$HASH|" "$CONF.in" > "$CONF"

# slapadd writes straight into the database files, so it must run before
# slapd. If data.mdb exists (after "podman restart"), keep the current tree.
if [ ! -f "$DATA/data.mdb" ]; then
    echo "Loading /ldif/viu.ldif into the database..."
    slapadd -f "$CONF" -l /ldif/viu.ldif
fi

# slapd drops to the ldap user (-u/-g): it must be able to read the config
# and own the files that slapadd created as root.
chown root:ldap "$CONF"
chmod 640 "$CONF"
chown -R ldap:ldap "$DATA"

# -d stats: stay in the foreground and log every operation (podman logs).
# exec: slapd becomes PID 1, so it receives the signal of "podman stop".
exec slapd -f "$CONF" -h "ldap:///" -u ldap -g ldap -d stats
