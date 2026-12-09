# docker-factorial-compose

The exercise of [`docker-factorial-manual`](../docker-factorial-manual/)
with **Docker Compose**: the two containers are described in
[`compose.yaml`](compose.yaml), and one command builds the images and
starts them. The images (`web/` and `writer/`) are the same as in the
manual version, and its README explains how they work.

| File | What it does |
|---|---|
| [`compose.yaml`](compose.yaml) | Describes the two containers: image, bind mount and port. |
| [`run.sh`](run.sh) | Runs `compose up` and asks the web server three times. |
| [`stop.sh`](stop.sh) | Runs `compose down`, which removes the two containers. |
| `web/`, `writer/` | The two images, as in the manual version. |

## From the commands to the file

Each option of the commands of the manual version has its line in
`compose.yaml`:

| Manual version (`run.sh`) | `compose.yaml` |
|---|---|
| `build -t factorial-web ./web` | `build: ./web` |
| `--init` | `init: true` |
| `-v "$PWD/data":/data` | `./data:/data` in `volumes` |
| `-v "$PWD/data":/data:ro` | `./data:/data:ro` in `volumes` |
| `-p 8080:80` | `"8080:80"` in `ports` |

There is no `--name`: Compose gives the names to the containers. The
commands below use the names of the services, `writer` and `web`.

## You need

**Docker** with the Compose plugin (`docker compose`), or **Podman** with
`podman-compose` (`podman compose`), and `curl`. `run.sh` uses Docker if
it is installed, and Podman if it is not. The commands of this README are
written with `docker`; with Podman, write `podman` instead.

Port 8080 of the host must be free.

## Running it

```sh
./run.sh
```

At the end it asks the web server three times:

```
==> Asking http://localhost:8080 three times, one every 5 seconds
6! = 720
0! = 1
12! = 479001600
```

The containers keep running. Without the script, the commands are:

```sh
docker compose up -d --build     # build the images, start the containers
curl http://localhost:8080
docker compose down              # stop and remove the containers
```

### Things to try

```sh
# The file on the host: the writer changes it every 5 seconds
watch -n 1 cat data/numero.txt

# What the writer is doing
docker compose logs -f writer

# The two containers see the same file
docker compose exec writer cat /data/numero.txt
docker compose exec web cat /data/numero.txt

# The web server has the folder read-only: "Read-only file system"
docker compose exec web sh -c 'echo 5 > /data/numero.txt'
```

### Stopping and cleaning

```sh
./stop.sh     # removes the two containers; the images and ./data stay

# Remove the containers and also the two images that Compose built
docker compose down --rmi local

# Remove the base image and the shared folder
docker rmi docker.io/library/alpine:3.22
rm -r data
```

## Notes

- With rootless Podman on Ubuntu, `./stop.sh` prints
  `rootless netns: kill network process: permission denied`. Compose puts
  the containers in a network of their own, and this is the AppArmor
  problem described in the notes of
  [`ldap-viu`](../ldap-viu/README.md#notes-for-ubuntu-apparmor). The
  containers and the network are removed anyway.
