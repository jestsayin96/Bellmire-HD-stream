#!/bin/sh
# Every test or soak launch goes through here: its own user data folder (never the real one), no Twitch, no hub.
# usage: sh tools/test_run.sh [extra godot args]      e.g.  JESTS_CAP=C:/some/folder sh tools/test_run.sh
REPO="$(cd "$(dirname "$0")/.." && pwd -W 2>/dev/null || pwd)"
BOX="$(dirname "$REPO")/jests_test_userdata/appdata"
mkdir -p "$BOX"
export APPDATA="$BOX"
export JESTS_NO_TWITCH=1
GODOT="${GODOT:-D:/1game/Godot_v4.7.2-stable_win64_console.exe}"
exec "$GODOT" --path "$REPO" ${AUDIO_DRIVER:+--audio-driver "$AUDIO_DRIVER"} "$@"
