#!/bin/bash
# Builds the C++ rules, dumps random play, and checks the game's rules against it.
set -e
cd "$(dirname "$0")/.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
g++ -O2 -std=c++20 -pthread -o "$tmp/levelsmith" tools/levelsmith/main.cpp
"$tmp/levelsmith" trace levels/*.txt > "$tmp/trace.txt"
"${GODOT:-godot}" --headless --path . --script tests/run_tests.gd -- "$tmp/trace.txt"
