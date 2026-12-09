#!/bin/sh
# CGI script: httpd runs it for each request and sends what it prints to
# the client.

# A CGI script prints the HTTP headers first, and then an empty line.
echo "Content-Type: text/plain"
echo

# The program opens numero.txt in its current directory.
# 2>&1: the client also gets the error messages.
cd /data
factorial 2>&1
