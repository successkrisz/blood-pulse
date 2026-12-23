#!/bin/sh
set -eu
PULSE_HOME=$(mktemp -d)
export PULSE_HOME
trap 'rm -f "$PULSE_HOME/lock" "$PULSE_HOME/timer.json" "$PULSE_HOME/before"; rmdir "$PULSE_HOME"' EXIT
p=./build/pulse
$p status | grep '25:00  ready'
$p set 42 3 12 | grep '42:00'
$p short | grep '03:00'
$p long | grep '12:00'
$p skip | grep '42:00'
$p start | grep running
sleep 1
$p pause | grep '41:5.  paused'
cp "$PULSE_HOME/timer.json" "$PULSE_HOME/before"
if $p set 0 3 4 || $p set 1 121 3 || $p set foo 2 3 || $p invalid; then exit 1; fi
cmp "$PULSE_HOME/timer.json" "$PULSE_HOME/before"
sed -i '' 's/"deadline":0/"deadline":1/;s/"completed":0/"completed":3/' "$PULSE_HOME/timer.json"
for i in 1 2 3 4 5 6; do $p status > /dev/null & done
wait
$p status | grep 'Long break  12:00  ready  ·  4 done'
$p json | grep '"bells":1'
echo 'bad data' > "$PULSE_HOME/timer.json"
if $p reset; then exit 1; fi
grep -q 'bad data' "$PULSE_HOME/timer.json"
echo 'CLI integration checks passed'
