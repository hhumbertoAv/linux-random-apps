# docker-factorial-manual

Two containers that share a folder of the host with a **bind mount**.
One container writes a random number to `numero.txt` every 5 seconds.
The other one has a web server and a small C program: for each request,
the server runs the program, which reads `numero.txt` and prints the
factorial of that number.

This is the manual version: the images are built and the containers are
started by hand, with the `build` and `run` commands of
[`run.sh`](run.sh).
[`docker-factorial-compose`](../docker-factorial-compose/) does the same
with Docker Compose.

## How it works

```
  host                           containers
                               ┌───────────────────────────────────┐
                               │ factorial-writer                  │
                        ┌──────┤   writer.sh writes a number to    │
                        │      │   /data/numero.txt every 5 s      │
  ./data/numero.txt ────┤      └───────────────────────────────────┘
     (bind mount)       │      ┌───────────────────────────────────┐
                        └──────┤ factorial-web                     │
                               │   httpd (port 80) runs factorial, │
  localhost:8080 ─────────────►│   which reads /data/numero.txt    │
                               └───────────────────────────────────┘
```

The two containers do not talk to each other. The only thing they share
is the folder `./data` of the host, which both of them see as `/data`.
A bind mount is not a copy: it is the same folder. When the writer
changes `numero.txt`, the web server and the host see the new number at
once.

The web server is BusyBox `httpd`, and it runs the program with CGI: for
each request it starts a script, and what the script prints is the
answer.

| File | What it does |
|---|---|
| [`run.sh`](run.sh) | Builds the two images, starts the two containers and asks the web server three times. |
| [`stop.sh`](stop.sh) | Removes the two containers. |
| [`web/factorial.c`](web/factorial.c) | The C program: reads an integer from `numero.txt` and prints its factorial. |
| [`web/index.cgi`](web/index.cgi) | The CGI script that the web server runs for each request. It runs `factorial` in the shared folder. |
| [`web/Dockerfile`](web/Dockerfile) | Image of the web server: Alpine + the compiled `factorial.c` + BusyBox `httpd`. |
| [`writer/writer.sh`](writer/writer.sh) | Writes a random number between 0 and 12 to `numero.txt` every 5 seconds. |
| [`writer/Dockerfile`](writer/Dockerfile) | Image of the writer: Alpine + `writer.sh`. |

The numbers go from 0 to 12 because 12! = 479001600 is the biggest
factorial that fits in a 32-bit `int`.

## You need

**Docker** or **Podman**, and `curl`. `run.sh` uses Docker if it is
installed, and Podman if it is not: both take the same commands. The
commands of this README are written with `docker`; with Podman, write
`podman` instead.

The first `./run.sh` downloads the base image (Alpine) and the compiler,
so it needs Internet. Port 8080 of the host must be free: the `ldap-viu`
example also uses it.

## Running it

```sh
./run.sh
```

At the end it asks the web server three times:

```
==> Asking http://localhost:8080 three times, one every 5 seconds
12! = 479001600
4! = 24
7! = 5040
```

The containers keep running. Open <http://localhost:8080> in a browser
and reload the page: the answer changes every 5 seconds (the same number
can come twice).

### Things to try

```sh
# The file on the host: the writer changes it every 5 seconds
watch -n 1 cat data/numero.txt

# What the writer is doing
docker logs -f factorial-writer

# The two containers see the same file
docker exec factorial-writer cat /data/numero.txt
docker exec factorial-web cat /data/numero.txt

# The web server has the folder read-only: "Read-only file system"
docker exec factorial-web sh -c 'echo 5 > /data/numero.txt'

# Write the number yourself. Stop the writer first, or it changes it again.
# (With Docker on Linux the file belongs to root: do this as root.)
docker stop factorial-writer
echo 10 > data/numero.txt
curl http://localhost:8080      # 10! = 3628800
echo 13 > data/numero.txt
curl http://localhost:8080      # 13 is not between 0 and 12
docker start factorial-writer
```

### Stopping and cleaning

```sh
./stop.sh     # removes the two containers; the images and ./data stay

# Remove the two images, the base image and the shared folder
docker rmi factorial-web factorial-writer
docker rmi docker.io/library/alpine:3.22
rm -r data
```

## Notes

- On a system with **SELinux** (Fedora, RHEL...), a container is not
  allowed to open a folder of the host, and it gets "Permission denied"
  in `/data`. Add the `z` option to the mounts of `run.sh`, which labels
  the folder for containers: `-v "$PWD/data":/data:z` for the writer and
  `-v "$PWD/data":/data:ro,z` for the web server.
