#!/bin/sh
# frame-rate sample in the capture harness. usage: sh tools/_fps.sh <label>
S="C:/hd adventure/jests_test_userdata/cap_fps"
rm -rf "$S"; mkdir -p "$S"; cp tools/_fps.gd "$S/010.gd"
export JESTS_NO_PERSIST=1 JESTS_CAP="$S"
timeout 400 sh tools/test_run.sh > "$S/out.log" 2>&1
grep -E "\[FPS\]|SCRIPT ERROR|at: GDScript|WELD" "$S/out.log" | head -20
