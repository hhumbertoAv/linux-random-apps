# ldap-viu

An OpenLDAP server in Podman containers, with a small directory tree for
`dc=viu,dc=es`, a web app to manage it (phpLDAPadmin) and a small Python
app that prints the tree. It is a demo to learn how LDAP stores its
data: do not use it as a real server.

## The tree

The tree has 3 levels below the root. The data is in
[`ldap/viu.ldif`](ldap/viu.ldif); all the people are invented.

```
dc=viu,dc=es                          root: the organization
└── c=ES                              level 1: country (Spain)
    ├── ou=Profesores                 level 2: organizational units
    │   ├── uid=lgarcia               level 3: people (inetOrgPerson)
    │   ├── uid=jmartinez
    │   └── uid=asanchez
    ├── ou=Alumnos
    │   ├── uid=plopez
    │   ├── uid=mruiz
    │   └── uid=dfernandez
    ├── ou=Administrativos
    │   ├── uid=cnavarro
    │   ├── uid=ivega
    │   └── uid=rmoreno
    ├── ou=Grupos
    │   ├── cn=profesores-informatica groups (groupOfNames, with "member")
    │   └── cn=delegados
    └── ou=Equipos
        ├── cn=srv-campus-virtual     devices (device, with "owner")
        └── cn=pc-secretaria-01
```

Each entry has a **DN** (Distinguished Name): its full path from the entry
up to the root, for example `uid=mruiz,ou=Alumnos,c=ES,dc=viu,dc=es`. The
first part (`uid=mruiz`) is the **RDN**, the name of the entry inside its
parent.

## How it works

The three containers run in one Podman **pod** (`viu`). The containers of
a pod share the same network, so they talk to each other on `localhost`,
and the ports are published once for the whole pod.

```
                         pod "viu"
host                  ┌────────────────────────────────────────┐
localhost:3389 ──────►│ viu-ldap   OpenLDAP (slapd)   port 389 │
                      │    ▲                ▲                  │
localhost:8080 ──────►│ viu-admin  phpLDAPadmin  port 80       │
                      │                     │                  │
./tree.sh ───────────►│ viu-tree   print_tree.py (runs once)   │
                      └────────────────────────────────────────┘
```

| File | What it does |
|---|---|
| [`run.sh`](run.sh) | Builds the 3 images, creates the pod, starts the server and the web app, and prints the tree. |
| [`tree.sh`](tree.sh) | Runs the tree app again (the pod must be running). |
| [`stop.sh`](stop.sh) | Removes the pod and its containers. |
| [`clean.sh`](clean.sh) | Removes everything: the pod, the project images (found by the label `project=ldap-viu`) and the base images. |
| [`ldap/Containerfile`](ldap/Containerfile) | Image of the LDAP server: Alpine + OpenLDAP. |
| [`ldap/slapd.conf`](ldap/slapd.conf) | Server configuration: schemas, access rules (ACLs), database. |
| [`ldap/entrypoint.sh`](ldap/entrypoint.sh) | Puts the admin password in the configuration, loads `viu.ldif` the first time, and starts `slapd`. |
| [`ldap/viu.ldif`](ldap/viu.ldif) | The entries of the tree, in LDIF format. |
| [`admin/Containerfile`](admin/Containerfile) | Image of phpLDAPadmin: Debian + Apache + PHP. |
| [`tree-app/Containerfile`](tree-app/Containerfile) | Image of the tree app: Python + the `ldap3` library. |
| [`tree-app/print_tree.py`](tree-app/print_tree.py) | Reads all the entries with one LDAP search and prints them as a tree, with a summary. |

A `Containerfile` is the same thing as a `Dockerfile`: Podman and Docker
both read it.

## You need

Only **podman**. The first `./run.sh` downloads the base images (Alpine,
Debian and Python), so it needs Internet and takes a few minutes. Rootless
Podman (as a normal user, without `sudo`) is enough.

## Running it

```sh
./run.sh
```

At the end it prints the tree:

```
LDAP tree of dc=viu,dc=es   [ldap://localhost:389, 2026-11-30 17:10:36 UTC]

dc=viu,dc=es  (Universidad Internacional de Valencia)
└── c=ES  (España)
    ├── ou=Administrativos  (Administrative staff)
    │   ├── uid=cnavarro  (Carmen Navarro, Secretaría académica)
    │   ├── uid=ivega  (Iván Vega, Soporte TI)
    │   └── uid=rmoreno  (Rosa Moreno, Admisiones)
    ├── ou=Alumnos  (Students)
...
Summary: 20 entries, 3 levels below the root
  people                  9
  organizational units    5
  groups                  2
  devices                 2
  organizations           1
  countries               1
```

### The web admin

Open <http://localhost:8080> and log in with:

- **Login DN:** `cn=admin,dc=viu,dc=es`
- **Password:** `admin`

There you can see the tree, and add, change or delete entries. After a
change, run `./tree.sh` to see the new state of the tree.

### Other things to try

```sh
# Print the tree again
./tree.sh

# See the server log: each connection and each operation (BIND, SRCH...)
podman logs viu-ldap

# Search with ldapsearch inside the container
podman exec viu-ldap ldapsearch -x -LLL -H ldap://localhost \
    -D cn=admin,dc=viu,dc=es -w admin \
    -b dc=viu,dc=es "(objectClass=inetOrgPerson)" cn title

# The same from the host, if you have ldap-utils installed (port 3389)
ldapsearch -x -LLL -H ldap://localhost:3389 \
    -D cn=admin,dc=viu,dc=es -w admin \
    -b ou=Grupos,c=ES,dc=viu,dc=es member

# Without logging in, the ACLs do not let you read the tree:
# "Insufficient access (50)"
ldapsearch -x -LLL -H ldap://localhost:3389 -b dc=viu,dc=es
```

### Another password

```sh
LDAP_ADMIN_PASSWORD=secret ./run.sh
LDAP_ADMIN_PASSWORD=secret ./tree.sh
```

### Stopping and cleaning

```sh
./stop.sh     # removes the pod and its containers; the images stay
./clean.sh    # removes everything, also the images (about 270 MB)
```

`podman pod stop viu` and `podman pod start viu` keep the changes made to
the tree. `./stop.sh` (and `./run.sh`, which starts from zero) removes
the containers, so the tree goes back to the content of `viu.ldif`.

After `./clean.sh`, the next `./run.sh` downloads the base images and
builds everything again. A base image that another image still uses only
loses its tag: its layers stay, so that other image keeps working.

## Notes for Ubuntu (AppArmor)

Recent Ubuntu versions have AppArmor profiles for `php-fpm` and `pasta`.
These profiles are also applied to the programs inside rootless
containers, and they break two common things:

- **Images that use php-fpm** (like `osixia/phpldapadmin`) show "Access
  denied": the `php-fpm` profile does not let it read the web files. That
  is why [`admin/Containerfile`](admin/Containerfile) runs PHP inside
  Apache (`mod_php`).
- **Custom networks** (`podman network create`) cannot be removed:
  `rootless netns: kill network process: permission denied`. A pod does
  not use that shared network, so this demo uses a pod.

You can see these errors with `journalctl -k | grep DENIED`.

