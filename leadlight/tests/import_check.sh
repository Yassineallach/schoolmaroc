#!/bin/sh
# Imports assets and prints script or shader errors.
cd "$(dirname "$0")/.." && godot --headless --import . 2>&1 | grep -E 'SCRIPT ERROR|Parse Error|at: GDS|SHADER ERROR'
