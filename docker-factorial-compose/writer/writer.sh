#!/bin/sh
# Writes a random number between 0 and 12 to /data/numero.txt every
# 5 seconds.

while true; do
    number=$(shuf -i 0-12 -n 1)
    echo "$number" > /data/numero.txt
    echo "Wrote $number"
    sleep 5
done
