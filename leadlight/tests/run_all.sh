#!/bin/sh
# Runs the headless tests in four parallel parts. Needs godot 4.7 on PATH.
cd "$(dirname "$0")/.."
T=$(mktemp -d)
for i in 0 1 2 3; do (godot --headless -s tests/run_tests.gd -- part=$i/4 > "$T/$i" 2>&1; echo $? > "$T/$i.code") & done
wait
grep -hE '^(FAIL|part|slow)|SCRIPT ERROR|Parse Error' "$T"/[0-3]
cat "$T"/*.code | grep -qv '^0$' && exit 1
grep -qE 'SCRIPT ERROR' "$T"/[0-3] && exit 1
exit 0
