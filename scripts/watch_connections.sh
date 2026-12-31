#!/usr/bin/env bash
# Runs a command while watching the app in the simulator; fails if the app opens a network connection.
#   scripts/watch_connections.sh <command> [arguments]
# Samples twice a second, so it complements check_privacy.sh, which looks for networking code.
set -euo pipefail
log=$(mktemp -d)
trap 'rm -rf "$log"' EXIT
touch "$log/seen" "$log/open"

# Proves that the method sees a connection on this machine before trusting its silence.
python3 -c 'import socket, time
s = socket.socket(); s.bind(("127.0.0.1", 0)); s.listen(); time.sleep(20)' &
control=$!
found=
for _ in 1 2 3 4 5 6 7 8 9 10; do
  if lsof -nP -a -i -p "$control" >/dev/null 2>&1; then found=1; break; fi
  sleep 0.5
done
kill "$control" 2>/dev/null || true
wait "$control" 2>/dev/null || true
[ -n "$found" ] || { echo "connection watch does not work here" >&2; exit 1; }

(
  while [ ! -e "$log/stop" ]; do
    for pid in $(pgrep -x GameApp || true); do
      echo "$pid" >> "$log/seen"
      lsof -nP -a -i -p "$pid" 2>/dev/null | sed 1d >> "$log/open" || true
    done
    sleep 0.5
  done
) &
watcher=$!
status=0
"$@" || status=$?
touch "$log/stop"
wait "$watcher" || true

samples=$(wc -l < "$log/seen" | tr -d ' ')
echo "connection watch: $samples samples of the running app"
[ "$samples" -gt 0 ] || { echo "the app was never seen running" >&2; exit 1; }
if [ -s "$log/open" ]; then echo "The app opened connections:" >&2; sort -u "$log/open" >&2; exit 1; fi
echo "connection watch passed: none opened"
exit "$status"
