#!/bin/sh
# Runs the headless tests side by side: logic in four parts, touches,
# the real game, the world, the languages, the ads, and the layout of every screen in four parts, then in all languages. Needs godot 4.7 on PATH.
cd "$(dirname "$0")/.."
T=$(mktemp -d)
for i in 0 1 2 3; do (godot --headless -s tests/run_tests.gd -- part=$i/4 > "$T/$i" 2>&1; echo $? > "$T/$i.code") & done
(godot --headless -s tests/touch.gd > "$T/4" 2>&1; echo $? > "$T/4.code") &
for i in 0 1 2 3; do
  (XDG_DATA_HOME="$T/home$i" godot --headless -s tests/drive_main.gd -- node=layout part=$i/4 > "$T/l$i" 2>&1; echo $? > "$T/l$i.code") &
done
(XDG_DATA_HOME="$T/home4" godot --headless -s tests/drive_main.gd -- node=play > "$T/5" 2>&1; echo $? > "$T/5.code") &
(XDG_DATA_HOME="$T/home5" godot --headless -s tests/drive_main.gd -- node=world > "$T/6" 2>&1; echo $? > "$T/6.code") &
(XDG_DATA_HOME="$T/home6" godot --headless -s tests/drive_main.gd -- node=words > "$T/7" 2>&1; echo $? > "$T/7.code") &
(XDG_DATA_HOME="$T/home7" godot --headless -s tests/drive_main.gd -- node=ads > "$T/8" 2>&1; echo $? > "$T/8.code") &
wait
for i in 0 1 2 3; do
  (XDG_DATA_HOME="$T/home$i" godot --headless -s tests/drive_main.gd -- node=layout part=$i/4 lang=all text=1,2 > "$T/t$i" 2>&1; echo $? > "$T/t$i.code") &
done
wait
grep -hE '^(FAIL|part|slow|touch|play|world|words|ads|layout)|SCRIPT ERROR|Parse Error' "$T"/[0-8] "$T"/[lt][0-3]
cat "$T"/*.code | grep -qv '^0$' && exit 1
grep -qE 'SCRIPT ERROR' "$T"/[0-8] "$T"/[lt][0-3] && exit 1
exit 0
