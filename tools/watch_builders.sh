#!/bin/bash
# watch_builders.sh <tasks folder> <agent id>=<name> ...
# Watches background agents by the age of their log file, <tasks folder>/<id>.output. Costs no model tokens.
# It prints a line only when an agent has written nothing for STUCK minutes (once per silence), and ends when
# all are done: <tasks folder>/<id>.done exists, or the log has not changed for GONE minutes.
# Settings: STUCK (8), GONE (30), EVERY = seconds between looks (300). macOS and Linux.
# Exit 0 all done, 2 bad call or no log at all (check the folder and the ids).
STUCK=${STUCK:-8}; GONE=${GONE:-30}; EVERY=${EVERY:-300}
[ $# -ge 2 ] || { echo "use: watch_builders.sh <tasks folder> <agent id>=<name> ..." >&2; exit 2; }
D=$1; shift
mtime() { stat -c %Y "$1" 2>/dev/null || stat -f %m "$1"; }
window=$(( (EVERY + 59) / 60 )); [ $window -ge 1 ] || window=1

found=0
for a in "$@"; do
  id=${a%%=*}
  if [ -f "$D/$id.output" ] || [ -f "$D/$id.done" ]; then found=1; else echo "${a#*=}: no log yet at $D/$id.output"; fi
done
[ $found -eq 1 ] || exit 2

while :; do
  left=0
  for a in "$@"; do
    id=${a%%=*}; name=${a#*=}
    [ -f "$D/$id.done" ] && continue
    # a log may be a link to a file elsewhere: readlink follows it
    [ -f "$D/$id.output" ] || continue
    f=$(readlink -f "$D/$id.output" 2>/dev/null || echo "$D/$id.output")
    age=$(( ( $(date +%s) - $(mtime "$f") ) / 60 ))
    [ $age -ge $GONE ] && continue
    left=$((left + 1))
    if [ $age -ge $STUCK ] && [ $age -lt $((STUCK + window)) ]; then echo "$name: nothing for $age minutes"; fi
  done
  [ $left -eq 0 ] && { echo "nobody works any more"; exit 0; }
  sleep "$EVERY"
done
