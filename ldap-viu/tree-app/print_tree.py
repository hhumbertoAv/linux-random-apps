#!/usr/bin/env python3
"""
Prints the LDAP tree of dc=viu,dc=es, like the "tree" command, and a summary.

Environment variables (tree.sh sets them):
    LDAP_URL, LDAP_BASE_DN, LDAP_BIND_DN, LDAP_PASSWORD
"""

import os
import sys
from collections import Counter
from datetime import datetime, timezone

from ldap3 import ALL_ATTRIBUTES, SUBTREE, Connection, Server
from ldap3.core.exceptions import LDAPException

URL = os.environ.get("LDAP_URL", "ldap://localhost:389")
BASE_DN = os.environ.get("LDAP_BASE_DN", "dc=viu,dc=es")
BIND_DN = os.environ.get("LDAP_BIND_DN", "cn=admin,dc=viu,dc=es")
PASSWORD = os.environ.get("LDAP_PASSWORD", "admin")


def read_entries():
    """Returns {dn: {attribute: [values]}} for every entry of the tree."""
    conn = Connection(Server(URL), BIND_DN, PASSWORD, auto_bind=True)
    # "(objectClass=*)" matches every entry: all entries have an objectClass.
    conn.search(BASE_DN, "(objectClass=*)", SUBTREE, attributes=ALL_ATTRIBUTES)
    entries = {e.entry_dn: e.entry_attributes_as_dict for e in conn.entries}
    conn.unbind()
    return entries


def parent_of(dn):
    # A simple split is enough because our DNs have no escaped commas ("\,").
    return dn.split(",", 1)[1]


def kind_of(attrs):
    classes = attrs.get("objectClass", [])
    for object_class, kind in [
        ("inetOrgPerson", "people"),
        ("groupOfNames", "groups"),
        ("device", "devices"),
        ("organizationalUnit", "organizational units"),
        ("country", "countries"),
        ("organization", "organizations"),
    ]:
        if object_class in classes:
            return kind
    return "other"


def label(name, attrs):
    kind = kind_of(attrs)
    if kind == "people":
        extra = f"{attrs['cn'][0]}, {attrs.get('title', ['?'])[0]}"
    elif kind == "groups":
        extra = f"{len(attrs['member'])} member(s)"
    else:
        extra = attrs.get("description", [""])[0]
    return f"{name}  ({extra})" if extra else name


def print_children(dn, children, entries, prefix=""):
    """prefix has a "│" for each level above that still has entries to print."""
    kids = sorted(children.get(dn.lower(), []))
    for i, kid in enumerate(kids):
        is_last = i == len(kids) - 1
        rdn = kid.split(",", 1)[0]
        print(prefix + ("└── " if is_last else "├── ") + label(rdn, entries[kid]))
        print_children(kid, children, entries, prefix + ("    " if is_last else "│   "))


def main():
    try:
        entries = read_entries()
    except LDAPException as error:
        print(f"Cannot read the tree from {URL}: {error}", file=sys.stderr)
        return 1

    # LDAP compares DNs without case, so the keys are in lower case.
    base = next((dn for dn in entries if dn.lower() == BASE_DN.lower()), None)
    if base is None:
        print(f"The base entry {BASE_DN} does not exist.", file=sys.stderr)
        return 1

    children = {}
    for dn in entries:
        if dn != base:
            children.setdefault(parent_of(dn).lower(), []).append(dn)

    # The image has no time zone data, so the time is shown in UTC.
    now = datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M:%S UTC")
    print(f"LDAP tree of {base}   [{URL}, {now}]\n")
    print(label(base, entries[base]))
    print_children(base, children, entries)

    base_rdns = base.count(",") + 1
    depth = max(dn.count(",") + 1 - base_rdns for dn in entries)
    kinds = Counter(kind_of(attrs) for attrs in entries.values())

    print(f"\nSummary: {len(entries)} entries, {depth} levels below the root")
    for kind, count in kinds.most_common():
        print(f"  {kind:<22}{count:>3}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
