#!/bin/sh

set -u

conf=$1
shell=$2
pidfile=$3

stop() {
	if [ -n "${pw:-}" ]; then
		kill "$pw" 2>/dev/null
		wait "$pw" 2>/dev/null
	fi
	rm -f "$pidfile"
	exit 0
}
trap stop TERM INT

pipewire -c "$conf" &
pw=$!
echo "$pw" > "$pidfile" 2>/dev/null

while kill -0 "$shell" 2>/dev/null; do
	kill -0 "$pw" 2>/dev/null || stop
	sleep 1
done
stop
