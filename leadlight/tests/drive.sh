#!/bin/sh
# Runs the real game on a virtual screen and plays a script of touches.
# Usage: drive.sh steps.jsonl [WIDTHxHEIGHT] [game arguments...]
# Progress goes to a throwaway folder, never to the real save.
STEPS=$(realpath "$1"); SIZE=${2:-1560x720}
[ $# -ge 2 ] && shift 2 || shift $#
cd "$(dirname "$0")/.."
HOMEDIR=${DRIVE_HOME:-$(mktemp -d)}
XDG_DATA_HOME="$HOMEDIR" xvfb-run -a -s "-screen 0 ${SIZE}x24" godot --audio-driver Dummy --rendering-driver opengl3 \
  --resolution "$SIZE" -s tests/drive_main.gd -- --script="$STEPS" "$@" 2>&1 | grep --line-buffered -vE '^$|Godot Engine|OpenGL API|WARNING: (Blend|No)|splash|load_image|setup_boot'
