#!/bin/sh
# Regenerates the panes listed in specs.txt. Usage: build.sh [seconds-per-level] [seed] [id...]
# With ids, only those levels are remade and the rest are kept. Composed panes (fold=) always stay as they are.
set -e
cd "$(dirname "$0")"
SECS=${1:-60}; SEED=${2:-1}
[ $# -ge 2 ] && shift 2 || shift $#
OUT=${OUT:-${TMPDIR:-/tmp}/leadlight-levels}
mkdir -p "$OUT"
rm -f "$OUT"/*.json
g++ -O2 -std=c++17 -o "$OUT/gen" gen.cpp
if [ $# -gt 0 ]; then IDS="$*"; else IDS=$(grep -v '^#' specs.txt | grep -v ' fold=' | cut -d' ' -f1); fi
echo $IDS | tr ' ' '\n' | xargs -P "$(nproc)" -I{} sh -c "'$OUT/gen' specs.txt {} $SECS $SEED > '$OUT/{}.new' && mv '$OUT/{}.new' '$OUT/{}.json' || rm -f '$OUT/{}.new'"
python3 - "$OUT" $IDS <<'EOF'
import glob, json, os, sys
out, *ids = sys.argv[1:]
for path in ["../../data/levels.json"] + glob.glob("../../data/isles/*.json"):
    old = json.load(open(path))
    if not any(pane["id"] in ids for pane in old):
        continue
    panes = []
    for pane in old:
        new = os.path.join(out, pane["id"] + ".json")
        if pane["id"] in ids and os.path.exists(new):
            pane = json.load(open(new))
        elif pane["id"] in ids:
            print("kept the old", pane["id"], file=sys.stderr)
        panes.append(json.dumps(pane, separators=(",", ":")))
    open(path, "w").write("[\n" + ",\n".join(panes) + "\n]\n")
EOF
