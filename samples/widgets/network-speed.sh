#!/bin/sh
# What comes in over the network. This one keeps
# running and prints a line whenever it has something new.
# lopix name: Network speed
# lopix runs: always
# lopix icon: download
# lopix show: graph

received() {
    total=0
    for card in /sys/class/net/*; do
        [ "${card##*/}" = lo ] && continue
        total=$((total + $(cat "$card/statistics/rx_bytes")))
    done
    echo "$total"
}

before=$(received)
while sleep 2; do
    now=$(received)
    speed=$(((now - before) / 2))
    before=$now
    echo "lopix value: $speed"
    if [ "$speed" -ge 1000000 ]; then
        echo "$((speed / 1000000)).$((speed / 100000 % 10)) MB/s"
    else
        echo "$((speed / 1000)) kB/s"
    fi
done
