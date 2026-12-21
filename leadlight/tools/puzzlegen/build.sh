#!/bin/sh
# Regenerates data/levels.json. Usage: build.sh [seconds-per-level] [seed] [id...]
# With ids, only those levels are remade and the rest are kept.
set -e
cd "$(dirname "$0")"
SECS=${1:-60}; SEED=${2:-1}
[ $# -ge 2 ] && shift 2 || shift $#
OUT=${OUT:-${TMPDIR:-/tmp}/leadlight-levels}
mkdir -p "$OUT"
g++ -O2 -std=c++17 -o "$OUT/gen" gen.cpp
if [ $# -gt 0 ]; then IDS="$*"; else IDS=$(grep -v '^#' specs.txt | cut -d' ' -f1); fi
echo $IDS | tr ' ' '\n' | xargs -P "$(nproc)" -I{} sh -c "'$OUT/gen' specs.txt {} $SECS $SEED > '$OUT/{}.new' && mv '$OUT/{}.new' '$OUT/{}.json' || rm -f '$OUT/{}.new'"
{ echo '['; for i in $(grep -v '^#' specs.txt | cut -d' ' -f1); do [ -f "$OUT/$i.json" ] && cat "$OUT/$i.json" || echo "missing $i" >&2; done | sed '$!s/$/,/'; echo ']'; } > ../../data/levels.json
