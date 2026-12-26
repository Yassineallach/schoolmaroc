#!/bin/sh
# Builds ../bin/leadlight-ads.aar. Needs ANDROID_HOME, and android/build of the game, which an Android export creates.
set -e
cd "$(dirname "$0")"
GAME=$(cd ../../.. && pwd)
T=$(mktemp -d)
unzip -qo "$GAME/android/build/libs/release/godot-lib.template_release.aar" classes.jar -d "$T"
"$GAME/android/build/gradlew" -p . -PgodotJar="$T/classes.jar" --project-cache-dir "$T/cache" assembleRelease
mkdir -p ../bin
cp build/outputs/aar/leadlight-ads-release.aar ../bin/leadlight-ads.aar
