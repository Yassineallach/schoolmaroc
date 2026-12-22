#!/bin/bash
# Builds the C++ rules, dumps random play, and checks the game's rules against it: once on the
# game's own levels, and once on random levels that mix every rule.
set -e
cd "$(dirname "$0")/.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
godot="${GODOT:-godot}"
g++ -O2 -std=c++20 -pthread -o "$tmp/levelsmith" tools/levelsmith/main.cpp
"$tmp/levelsmith" trace levels/*.txt > "$tmp/trace.txt"
python3 tests/soup.py "${SEED:-1}" 250 > "$tmp/soup.txt"
"$tmp/levelsmith" trace "$tmp/soup.txt" > "$tmp/soup.trace"
"$godot" --headless --path . --script tests/run_tests.gd -- "$tmp/soup.trace" "$tmp/soup.txt" > "$tmp/soup.log" 2>&1 & soup=$!
failed=0
"$godot" --headless --path . --script tests/run_tests.gd -- "$tmp/trace.txt" || failed=1
wait $soup || failed=1
tail -n 2 "$tmp/soup.log"
exit $failed
