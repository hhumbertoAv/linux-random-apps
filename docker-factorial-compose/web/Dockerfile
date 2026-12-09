FROM docker.io/library/alpine:3.22

# gcc and musl-dev compile the program. busybox-extras has httpd, the web
# server of BusyBox.
RUN apk add --no-cache gcc musl-dev busybox-extras

COPY factorial.c /src/factorial.c
RUN gcc -Wall -Wextra -o /usr/local/bin/factorial /src/factorial.c

# httpd runs cgi-bin/index.cgi when a client asks for "/". The script must
# be executable.
COPY index.cgi /www/cgi-bin/index.cgi
RUN chmod +x /www/cgi-bin/index.cgi

EXPOSE 80

# -f: stay in the foreground, so that the container keeps running.
CMD ["httpd", "-f", "-p", "80", "-h", "/www"]
